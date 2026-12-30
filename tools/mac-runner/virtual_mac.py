# SPDX-License-Identifier: MPL-2.0
"""The outside world behind mac_runner.py: the clock, Tart, this Mac, and one throwaway virtual Mac.

Tests fake the first three. The folders are setup.sh's.
"""
import collections, contextlib, fcntl, hashlib, json, os, re, shutil, signal, socket, stat, subprocess, threading, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
SUPPORT = Path.home() / "Library/Application Support/forge-mac-runner"
SOFTNET = Path("/usr/local/libexec/forge-mac-runner/softnet")
FREE_GB = 20
COPY = re.compile(r"forge-mac-[0-9a-f]{32}")
GUEST = "/private/tmp/forge-guest.sh"   # where guest.sh goes in a copy
Done = collections.namedtuple("Done", "code out")   # code is None when the time ran out


class Failed(Exception):
    """A step didn't work; the message says which, and why."""


class Clock:
    now = staticmethod(time.time)   # a clock on the wall, which goes on while this Mac sleeps
    sleep = staticmethod(time.sleep)


def end_group(process):
    with contextlib.suppress(ProcessLookupError, PermissionError):
        os.killpg(process.pid, signal.SIGKILL)


class Running:
    """A command that goes on in the background. Its output goes to a log, without the secret."""

    def __init__(self, process, log, stdin, secret):
        self.process, self.poll = process, self._poll
        self.threads = [threading.Thread(target=self._copy, args=(log, secret), daemon=True)]
        if stdin is not None:
            self.threads.append(threading.Thread(target=self._feed, args=(stdin,), daemon=True))
        for thread in self.threads:
            thread.start()

    def _copy(self, log, secret):
        with open(os.open(log, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as file, self.process.stdout:
            for line in self.process.stdout:
                file.write(line.replace(secret, "***") if secret else line)
                file.flush()

    def _feed(self, text):
        with contextlib.suppress(BrokenPipeError):
            self.process.stdin.write(text)
            self.process.stdin.close()

    def _poll(self):
        code = self.process.poll()
        if code is not None:
            self.threads[0].join(timeout=5)
        return code

    def kill(self):
        end_group(self.process)


class Tart:
    def __init__(self, program=None, softnet_folder=SOFTNET.parent):
        version = json.loads((HERE / "config.json").read_text(encoding="utf-8"))["tart"]["version"]
        self.program = Path(program or SUPPORT / f"tart-{version}/tart.app/Contents/MacOS/tart")
        # Tart starts the first softnet on its PATH. Without TART_NO_AUTO_PRUNE it may delete images when space is short.
        # TART_HOME is setup.sh's folder, whatever the caller's says.
        self.environment = {"PATH": f"{softnet_folder}:/usr/bin:/bin:/usr/sbin:/sbin", "TART_NO_AUTO_PRUNE": "1",
                            "TART_HOME": str(Path.home() / ".tart"),
                            **{name: os.environ[name] for name in ("HOME", "USER", "LOGNAME", "TMPDIR") if name in os.environ}}

    def _open(self, arguments, **options):
        # A group of its own, so that Ctrl-C reaches only mac_runner.py, which then ends things in order.
        try:
            return subprocess.Popen([str(self.program), *arguments], env=self.environment, start_new_session=True,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **options)
        except FileNotFoundError:
            raise Failed(f"Tart isn't at {self.program}: run setup.sh") from None

    def call(self, *arguments, seconds, stdin=None):
        process = self._open(arguments, stdin=subprocess.DEVNULL if stdin is None else subprocess.PIPE)
        try:
            out, _ = process.communicate(stdin, timeout=seconds)
            return Done(process.returncode, out.decode(errors="replace"))
        except subprocess.TimeoutExpired:
            return Done(None, "")
        finally:
            if process.returncode is None:
                end_group(process)
                process.wait()
            process.stdout.close()

    def start(self, *arguments, log, stdin=None, secret=None):
        process = self._open(arguments, stdin=subprocess.DEVNULL if stdin is None else subprocess.PIPE, text=True, errors="replace")
        return Running(process, log, stdin, secret)


def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as file:
        for block in iter(lambda: file.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


class Mac:
    """This Mac: what setup.sh put here, its addresses, and the notes and logs a run leaves."""

    def __init__(self, config, image):
        self.config, self.image, self.tart, self.clock = config, image, Tart(), Clock()
        self.logs = SUPPORT / "logs"
        self.archive = SUPPORT / "downloads" / config["runner"]["url"].split("/")[-1]

    def problems(self):
        found = []
        free = shutil.disk_usage(Path.home()).free / 1e9
        if free < FREE_GB:
            found.append(f"a build needs {FREE_GB} GB free, and this Mac has {free:.0f}")
        if not self.archive.is_file() or sha256(self.archive) != self.config["runner"]["sha256"]:
            found.append("GitHub's runner isn't here, or isn't the one config.json names: run setup.sh")
        try:
            its = SOFTNET.stat()
            if its.st_uid != 0 or not its.st_mode & stat.S_ISUID or its.st_mode & (stat.S_IWGRP | stat.S_IWOTH):
                found.append(f"{SOFTNET} doesn't have administrator rights that only an administrator can change: run setup.sh")
            elif sha256(SOFTNET) != self.config["softnet"]["binary_sha256"]:
                found.append(f"{SOFTNET} isn't the one config.json names: run setup.sh")
        except FileNotFoundError:
            found.append("Softnet isn't installed: run setup.sh")
        try:
            if self.image not in copies(self.tart):
                found.append(f"the image {self.image} isn't here: run setup.sh")
        except Failed as reason:
            found.append(str(reason))
        return found

    def home_addresses(self):
        """host|port pairs on the home network that answer this Mac now, so that silence towards a copy
        means something: the router's, and the ones in the file home-addresses (the printer's), one a line."""
        route = subprocess.run(["/sbin/route", "-n", "get", "default"], capture_output=True, text=True).stdout
        router = re.search(r"gateway: (\S+)", route)
        wanted = [f"{router.group(1)}|{port}" for port in (53, 80, 443)] if router else []
        with contextlib.suppress(FileNotFoundError):
            wanted += (SUPPORT / "home-addresses").read_text(encoding="utf-8").split()
        return [address for address in wanted if self._answers(address)]

    @staticmethod
    def _answers(address):
        host, _, port = address.partition("|")
        try:
            socket.create_connection((host, int(port)), timeout=2).close()
            return True
        except OSError:
            return False

    def own_addresses(self):
        found = subprocess.run(["/sbin/ifconfig"], capture_output=True, text=True).stdout
        return sorted({a for a in re.findall(r"^\s+inet6? ([0-9a-f.:]+)", found, re.M) if a != "::1" and not a.startswith("127.")})

    @contextlib.contextmanager
    def listener(self):
        """A port of this Mac that counts who reaches it, over TCP and UDP, IPv4 and IPv6. Gives the
        port and the count so far."""
        hits, port, sockets = [], 0, []
        try:
            for family, anywhere, self_address in ((socket.AF_INET, "0.0.0.0", "127.0.0.1"), (socket.AF_INET6, "::", "::1")):
                for kind in (socket.SOCK_STREAM, socket.SOCK_DGRAM):
                    s = socket.socket(family, kind)
                    sockets.append(s)
                    if family == socket.AF_INET6:
                        s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
                    s.bind((anywhere, port))
                    port = s.getsockname()[1]
                    if kind == socket.SOCK_STREAM:
                        s.listen()
                    s.setblocking(False)
                    # It must count this Mac's own try, or its silence would prove nothing.
                    with socket.socket(family, kind) as own:
                        own.settimeout(2)
                        own.connect((self_address, port))
                        own.send(b"x")
                        time.sleep(0.1)
                        if not self._arrived(s):
                            raise Failed(f"this Mac's own test port didn't answer on {self_address}")

            def count():
                hits.extend(s for s in sockets if self._arrived(s))
                return len(hits)
            yield port, count
        finally:
            for s in sockets:
                s.close()

    @staticmethod
    def _arrived(s):
        try:
            if s.type == socket.SOCK_STREAM:
                s.accept()[0].close()
            else:
                s.recv(1)
            return True
        except BlockingIOError:
            return False

    @contextlib.contextmanager
    def one_at_a_time(self):
        self.logs.mkdir(parents=True, exist_ok=True)
        with open(SUPPORT / "lock", "w") as file:   # macOS lets go of it when this process ends, however it ends
            try:
                fcntl.flock(file, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                raise Failed("another run is going on this Mac") from None
            yield

    def runner_archive(self):
        return self.archive.read_bytes()

    # What prepare made: {"version": 1, "image", "commit", "made": seconds since 1970}
    def prepared(self, repo):
        with contextlib.suppress(FileNotFoundError):
            return json.loads((SUPPORT / f"prepared-{repo}.json").read_text(encoding="utf-8"))
        return None

    def note_prepared(self, repo, note):
        file = SUPPORT / f"prepared-{repo}.json"
        new = file.with_suffix(".new")
        new.write_text(json.dumps({"version": 1, **note}), encoding="utf-8")
        new.replace(file)


def copies(tart):
    """Every virtual Mac and image Tart has, with its state."""
    done = tart.call("list", "--format", "json", seconds=60)
    if done.code != 0:
        raise Failed(f"Tart can't list its virtual Macs: {done.out.strip() or 'no answer in 60 seconds'}")
    return {entry["Name"]: entry["State"] for entry in json.loads(done.out)}


def leftovers(tart):
    return [name for name in copies(tart) if COPY.fullmatch(name)]


def delete(tart, name, process=None):
    """Shuts a copy down, by force if it won't, and deletes it. It counts as deleted once Tart no longer lists it."""
    why = ""
    for patience in (30, 0):
        tart.call("stop", name, "--timeout", str(patience), seconds=patience + 15)
        if process:
            process.kill()
        why = tart.call("delete", name, seconds=60).out.strip() or why
        with contextlib.suppress(Failed):
            if name not in copies(tart):
                return
    raise Failed(f"{name} is still on this Mac{': ' + why if why else ''}")


class Copy:
    """One throwaway virtual Mac. guest.sh, inside it, does the steps."""

    def __init__(self, mac, name, source):
        self.mac, self.tart, self.clock, self.name, self.source, self.process = mac, mac.tart, mac.clock, name, source, None

    def _must(self, what, done):
        if done.code is None:
            raise Failed(f"{what}: no answer in time")
        if done.code != 0:
            raise Failed(f"{what}: {done.out.strip()[-2000:] or f'exit status {done.code}'}")

    def step(self, what, *arguments, seconds, stdin=None):
        """One of guest.sh's steps. A login shell gives it the PATH the image sets."""
        self._must(what, self.tart.call("exec", *(["-i"] if stdin is not None else []), self.name, "/bin/zsh", "-lc",
                                        'exec /bin/bash "$0" "$@"', GUEST, *arguments, seconds=seconds, stdin=stdin))

    def upload(self, data, path):
        self._must(f"copying {path} in", self.tart.call("exec", "-i", self.name, "/bin/bash", "-c", 'cat > "$1"', "_", path, seconds=120, stdin=data))

    def boot(self):
        self._must("copying the virtual Mac", self.tart.call("clone", self.source, self.name, seconds=120))
        self._must("setting its size", self.tart.call("set", self.name, "--cpu", "8", "--memory", "16384", seconds=30))
        # Softnet blocks home networks by itself, and with these, this Mac too, except for name lookups.
        self.process = self.tart.start(
            "run", "--no-graphics", "--no-audio", "--no-clipboard", "--no-usb-accessories", "--net-softnet-block=@host",
            "--net-softnet-allow=out proto udp @host port 53,out proto tcp @host port 53", self.name, log=self.mac.logs / f"{self.name}-tart.log")
        self.await_desktop()
        self.upload((HERE / "guest.sh").read_bytes(), GUEST)
        self.step("turning off remote login and screen sharing", "lock-down", seconds=60)
        self.step("setting its language", "in-english", seconds=180)

    def await_desktop(self):
        """Simulators need a desktop that's signed in, and the image's helper runs as part of it."""
        ready = 'ready=ready; [ "$(launchctl managername)" = Aqua ] && pgrep -x Dock > /dev/null && pgrep -x Finder > /dev/null'
        deadline = self.clock.now() + 120
        while self.process.poll() is None and self.clock.now() < deadline:
            if self.tart.call("exec", self.name, "/bin/bash", "-c", ready, "ready", seconds=10).code == 0:
                return
            self.clock.sleep(2)
        raise Failed(f"the virtual Mac's desktop wasn't ready in 2 minutes; Tart's own words: {self.mac.logs / (self.name + '-tart.log')}")

    def check_network(self):
        """From inside the copy: the home network and this Mac can't be reached, and GitHub can."""
        home = self.mac.home_addresses()
        if not home:
            raise Failed("nothing on the home network answers this Mac, so a blocked try would prove nothing. "
                         f"Put the printer's address in {SUPPORT / 'home-addresses'}, as <address>|<port>")
        with self.mac.listener() as (port, hits):
            self.step("checking its network", "network", str(port), *home, *(f"{a}|{port}" for a in self.mac.own_addresses()), seconds=120)
            if hits():
                raise Failed("checking its network: something reached this Mac's test port")

    def install_runner(self, digest):
        self.upload(self.mac.runner_archive(), "/private/tmp/forge-runner.tar.gz")
        self.upload((HERE / "gate.sh").read_bytes(), "/private/tmp/forge-gate.sh")
        self.step("installing GitHub's runner", "install", "/private/tmp/forge-runner.tar.gz", digest, "/private/tmp/forge-gate.sh", seconds=120)

    def run_job(self, run_id, repository, runner_pass, log):
        return self.tart.start("exec", "-i", self.name, "/bin/zsh", "-lc", 'exec /bin/bash "$0" "$@"', GUEST, "run", run_id, repository,
                               log=log, stdin=runner_pass + "\n", secret=runner_pass)

    def alive(self):
        return self.tart.call("exec", self.name, "/bin/echo", "alive", seconds=30).code == 0

    def shut_down(self):
        """From inside, so that everything is saved."""
        self.tart.call("exec", self.name, "/bin/bash", GUEST, "shut-down", seconds=30)   # it may end before it answers
        deadline = self.clock.now() + 120
        while self.process.poll() is None:
            if self.clock.now() >= deadline:
                raise Failed("the virtual Mac didn't shut down in 2 minutes")
            self.clock.sleep(1)

    def delete(self):
        delete(self.tart, self.name, self.process)
