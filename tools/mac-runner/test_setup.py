# SPDX-License-Identifier: MPL-2.0
"""setup.sh, with its folders moved to a scratch one and sudo, curl and Tart replaced."""
import hashlib, json, plistlib, subprocess, sys, tempfile, unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONFIG = json.loads((HERE / "config.json").read_text())
IMAGE = f"{CONFIG['image']['name']}@{CONFIG['image']['digest']}"
MAC = unittest.skipUnless(sys.platform == "darwin", "macOS's own plist tools")
PREPARED = "forge-mac-prepared-forge-ios"
SOFTNET = {"DHCPLeaseTimeSecs": 600, "dhcp_ignore_client_identifier": True}


class Setup(unittest.TestCase):
    def setUp(self):
        self.folder = Path(tempfile.mkdtemp())
        self.root, self.support = self.folder / "root", self.folder / "support"
        self.settings = self.folder / "sharing.plist"
        self.binary = self.folder / "softnet"
        self.binary.write_text("softnet itself")
        self.home = self.folder / ".tart"
        self.list = self.home / "list"
        self.cached = self.home / "cache/OCIs" / CONFIG["image"]["name"] / CONFIG["image"]["digest"]
        self.partial = self.home / "tmp" / hashlib.md5(IMAGE.encode()).hexdigest()
        self.sum = hashlib.sha256(b"softnet itself").hexdigest()

    # install without the owner, which only root can set. The fakes of Tart and tmutil keep what they
    # know in files. Like the real one, this Tart clears away a stopped download on every command but pull.
    FAKES = """
install() { local rest=(); while [ $# -gt 0 ]; do case $1 in -o|-g) shift 2;; *) rest+=("$1"); shift;; esac; done; command install "${rest[@]}"; }
trusted() { [ -d "$1" ]; }
tmutil() { echo "tmutil $*" >> "$FOLDER/log"; [ -z "$NO_TMUTIL" ] || return 1; case $1 in
  isexcluded) if [ -e "$2/excluded" ]; then echo "[Excluded]  $2"; else echo "[Included]  $2"; fi;;
  addexclusion) touch "$2/excluded";; removeexclusion) [ -n "$NO_REMOVE" ] || rm "$2/excluded";; esac; }
has_rights() { [ -e "$1" ]; }

sudo() { echo "sudo $*" >> "$FOLDER/log"; [ -z "$NO_SUDO" ] || return 1; }
give_rights() { echo "rights $*" >> "$FOLDER/log"; }
"""
    TART = """#!/bin/bash
echo "tart $* prune=$TART_NO_AUTO_PRUNE" >> "$FOLDER/log"; list=$TART_HOME/list
if [ "$1" != pull ] && [ -z "$PULLING" ]; then rm -rf "$TART_HOME/tmp"; fi; case $1 in
  list) cat "$list" 2>/dev/null; [ -z "$DEAF" ];;
  pull) [ -z "$NO_PULL" ] || { mkdir -p "$TART_HOME/tmp/$(printf %s "$2" | (md5 -q 2>/dev/null || md5sum) | cut -c 1-32)"; exit 1; }
    folder="$TART_HOME/cache/OCIs/${2/@//}"; mkdir -p "$folder"; touch "$folder/config.json"; echo "$2" >> "$list";;
  delete) [ -n "$STUCK" ] || { grep -v -x -F -- "$2" "$list" > "$list.new"; mv "$list.new" "$list"; };; esac
"""

    def bash(self, script, **env):
        setup = (f'source "{HERE}/setup.sh"\nroot_folder="{self.root}"; support="{self.support}"; settings="{self.settings}"\n' + self.FAKES)
        return subprocess.run(["/bin/bash", "-c", setup + script], capture_output=True, text=True, timeout=30,
                              env={"PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": str(self.folder), "FOLDER": str(self.folder),
                                   "NO_SUDO": "", "STUCK": "", "DEAF": "", "NO_TMUTIL": "", "NO_REMOVE": "", "NO_PULL": "", "PULLING": "", **env})

    def log(self):
        log = self.folder / "log"
        return log.read_text() if log.exists() else ""

    def install(self, script="", expected=None, **env):
        return self.bash(f'{script}\ninstall_as_root "{self.binary}" "{expected or self.sum}"', **env)

    # --- The part with the password

    def test_softnet_gets_its_rights_only_after_its_fingerprint_is_checked(self):
        result = self.install()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.root / "softnet").read_text(), "softnet itself")
        self.assertEqual(self.log(), f"rights {self.root}/softnet\n")

    def test_rights_that_did_not_take_are_an_error(self):
        script = f'source "{HERE}/setup.sh"; chmod() {{ :; }}; give_rights "$1"'
        self.assertNotEqual(subprocess.run(["/bin/bash", "-c", script, "_", str(self.binary)], capture_output=True).returncode, 0)

    def test_another_softnet_gets_nothing(self):
        result = self.install(expected="0" * 64, script="")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("fingerprint", result.stderr)
        self.assertEqual([p.name for p in self.root.iterdir() if p.name.startswith("softnet")], [])
        self.assertNotIn("rights", self.log())

    def test_the_fingerprint_is_the_copys_not_the_sources(self):
        # Whoever owns the source could change it after a check there.
        swap = 'eval "$(declare -f install | sed "1s/install/really_install/")"; install() { really_install "$@"; case "$*" in *softnet.new) echo other > "$root_folder/softnet.new";; esac; }'
        result = self.install(script=swap)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("fingerprint", result.stderr)
        self.assertEqual([p.name for p in self.root.iterdir() if p.name.startswith("softnet")], [])

    def test_the_root_part_runs_nothing_from_the_callers_path(self):
        fakes = self.folder / "fakes"
        fakes.mkdir()
        for name in ("dirname", "uname", "id", "cat", "install", "find", "shasum", "cut", "rm", "mkdir", "python3"):
            (fakes / name).write_text(f'#!/bin/bash\necho {name} >> "{self.folder}/ran"\nPATH=/usr/bin:/bin exec {name} "$@"\n')
            (fakes / name).chmod(0o755)
        # Without root it stops at its first check, after everything that comes before that.
        result = subprocess.run(["/bin/bash", str(HERE / "setup.sh"), "--as-root", "remove"], capture_output=True, text=True, cwd=self.folder,
                                env={"PATH": f"{fakes}:/usr/bin:/bin", "HOME": str(self.folder)})
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.folder / "ran").exists(), result.stderr)

    def test_refuses_a_folder_someone_else_could_change(self):
        result = self.install(script="trusted() { return 1; }")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.root / "softnet").exists())

    def test_what_counts_as_the_administrators_folder(self):
        real = subprocess.run(["/bin/bash", "-c", f'source "{HERE}/setup.sh"; trusted /usr; echo $?; trusted "$1"; echo $?; trusted /nonexistent; echo $?; '
                               'ln -s /usr "$1/link"; trusted "$1/link"; echo $?', "_", str(self.folder)], capture_output=True, text=True)
        self.assertEqual(real.stdout.split(), ["0", "1", "1", "1"], real.stderr)

    # --- The network settings

    @MAC
    def test_settings_that_were_not_there_are_deleted_again(self):
        self.assertEqual(self.install().returncode, 0)
        self.settings.write_bytes(plistlib.dumps({"bootpd": SOFTNET}))
        self.assertEqual(self.bash("remove_as_root").returncode, 0)
        self.assertFalse(self.settings.exists())
        self.assertFalse(self.root.exists())

    @MAC
    def test_settings_that_were_there_come_back_and_later_changes_stay(self):
        before = {"bootpd": {"DHCPLeaseTimeSecs": 86400, "mine": [1, 2]}, "Other": "x"}
        self.settings.write_bytes(plistlib.dumps(before))
        self.assertEqual(self.install().returncode, 0)
        self.settings.write_bytes(plistlib.dumps({"bootpd": SOFTNET, "Other": "changed later"}))
        # A second set-up must not take Softnet's own values for the ones from before.
        self.assertEqual(self.install().returncode, 0)
        result = self.bash("remove_as_root")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(plistlib.loads(self.settings.read_bytes()), {"bootpd": before["bootpd"], "Other": "changed later"})

    @MAC
    def test_settings_someone_else_added_since_stay(self):
        self.assertEqual(self.install().returncode, 0)
        self.settings.write_bytes(plistlib.dumps({"bootpd": SOFTNET, "Other": "x"}))
        result = self.bash("remove_as_root")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(plistlib.loads(self.settings.read_bytes()), {"Other": "x"})

    @MAC
    def test_settings_that_cannot_be_restored_keep_what_was_saved(self):
        self.settings.write_bytes(plistlib.dumps({"bootpd": {"a": 1}}))
        self.assertEqual(self.install().returncode, 0)
        self.settings.write_text("broken")
        self.assertNotEqual(self.bash("remove_as_root").returncode, 0)
        self.assertTrue((self.root / "settings-before.plist").exists())
        self.assertFalse((self.root / "softnet").exists())   # its rights go all the same

    def test_refuses_when_softnet_is_there_but_the_saved_settings_are_not(self):
        self.root.mkdir()
        (self.root / "softnet").write_text("x")
        result = self.install()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("settings", result.stderr)

    def test_a_folder_left_half_made_goes(self):
        # Set-up stopped before the settings were saved, or removal stopped during its last step.
        for left in ([], ["bootpd.plist"], ["settings-before.plist.new"]):
            self.root.mkdir()
            for name in left:
                (self.root / name).write_text("x")
            result = self.bash("remove_as_root")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse(self.root.exists())

    def test_softnet_without_saved_settings_fails_every_time(self):
        self.root.mkdir()
        (self.root / "softnet").write_text("x")
        for _ in range(2):
            result = self.bash("remove_as_root")
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("weren't saved", result.stderr)

    def test_removing_nothing_is_fine(self):
        self.assertEqual(self.bash("remove_as_root").returncode, 0)

    # --- The downloads

    def fetch(self, content=b"right", served=b"right", size=5):
        self.support.mkdir(exist_ok=True)
        if content is not None:
            (self.support / "file").write_bytes(content)
        (self.folder / "served").write_bytes(served)
        curl = 'curl() { echo "curl $*" >> "$FOLDER/log"; cp "$FOLDER/served" "$3"; }; '
        return self.bash(curl + f'fetch https://x/file "$support/file" {size} {hashlib.sha256(b"right").hexdigest()}')

    def test_a_file_that_is_there_is_not_downloaded_again(self):
        self.assertEqual(self.fetch().returncode, 0)
        self.assertNotIn("curl", self.log())

    def test_a_missing_or_damaged_file_is_downloaded(self):
        for content in (None, b"wrong"):
            self.assertEqual(self.fetch(content).returncode, 0)
            self.assertEqual((self.support / "file").read_bytes(), b"right")
        self.assertEqual(self.log().count("curl"), 2)

    def test_a_download_that_does_not_match_is_not_kept(self):
        self.assertNotEqual(self.fetch(None, served=b"wrong").returncode, 0)
        self.assertEqual(list(self.support.iterdir()), [])

    # --- The whole of it

    def whole(self, script, **env):
        self.support.joinpath("downloads").mkdir(parents=True, exist_ok=True)
        program = self.folder / "t/tart.app/Contents/MacOS/tart"
        program.parent.mkdir(parents=True, exist_ok=True)
        program.write_text(self.TART)
        program.chmod(0o755)
        fakes = """fetch() { case $2 in *tart*) mkdir -p "$(dirname "$2")"; tar -czf "$2" -C "$FOLDER/t" .;; *softnet*) tar -czf "$2" -C "$FOLDER" softnet;; esac; }
free_gb() { echo "${FREE:-300}"; }
"""
        return self.bash(fakes + script, **env)

    def test_install_asks_for_the_password_once_and_pulls_the_pinned_image(self):
        result = self.whole("set_up")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.log().count("sudo "), 1)
        self.assertIn(CONFIG["softnet"]["binary_sha256"], self.log())
        self.assertIn(f"tart pull {IMAGE} prune=1", self.log())
        self.assertIn("tmutil addexclusion", self.log())
        self.assertIn("ready", result.stdout)
        self.assertEqual(self.whole("set_up").returncode, 0)
        self.assertEqual(self.log().count("tart pull"), 1)

    def test_no_password_when_softnet_is_there_with_its_rights(self):
        self.whole("set_up")
        self.softnet_in_place()
        there = 'value() { if [ "$2" = binary_sha256 ]; then echo "$SUM"; else really_value "$@"; fi; }\n'
        there = 'eval "$(declare -f value | sed "1s/value/really_value/")"\n' + there + "trusted() { [ -d \"$1\" ]; }\n"
        self.assertEqual(self.whole(there + "set_up", SUM=self.sum).returncode, 0)
        self.assertEqual(self.log().count("sudo "), 1)
        for trouble in ("has_rights() { return 1; }\n", "trusted() { return 1; }\n", "sum() { echo other; }\n", 'rm "$root_folder/no-settings-before"\n'):
            before = self.log().count("sudo ")
            self.whole(there + trouble + "set_up", SUM=self.sum)
            self.assertEqual(self.log().count("sudo "), before + 1, trouble)

    def softnet_in_place(self):
        self.root.mkdir(exist_ok=True)
        (self.root / "softnet").write_text("softnet itself")
        (self.root / "no-settings-before").write_text("")

    def test_a_stopped_download_goes_on(self):
        self.assertNotEqual(self.whole("set_up", NO_PULL="1").returncode, 0)
        self.assertTrue(self.partial.is_dir())
        lists = self.log().count("tart list")
        self.whole("set_up", NO_PULL="1")
        self.assertEqual(self.log().count("tart list"), lists, "every Tart command but pull throws a stopped download away")
        self.assertTrue(self.partial.is_dir())
        # What it already holds counts as room.
        self.assertEqual(self.whole("used_gb() { echo 60; }\nset_up", FREE="60").returncode, 0)

    def test_remove_clears_a_stopped_download(self):
        self.whole("set_up", NO_PULL="1")
        result = self.whole("take_away")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(self.partial.exists())

    def test_remove_refuses_during_a_download(self):
        self.whole("set_up", NO_PULL="1")
        result = self.whole("take_away", PULLING="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("downloading", result.stderr)
        self.assertTrue(self.support.exists())

    def test_no_password_no_image(self):
        result = self.whole("set_up", NO_SUDO="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("tart pull", self.log())
        self.assertNotIn("ready", result.stdout)

    def test_the_image_needs_room(self):
        result = self.whole("set_up", FREE="100")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("GB", result.stderr)
        self.assertNotIn("sudo", self.log())

    def test_remove_takes_only_what_is_ours(self):
        self.whole("set_up")
        with self.list.open("a") as names:
            names.write("forge-mac-prepared-forge-ios\nsomeone-elses\n")
        result = self.whole("take_away")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.list.read_text(), "someone-elses\n")
        self.assertFalse(self.support.exists())
        self.assertIn("tmutil removeexclusion", self.log())

    def test_remove_refuses_while_a_run_has_a_copy(self):
        self.whole("set_up")
        with self.list.open("a") as names:
            names.write("forge-mac-0123\n")
        result = self.whole("take_away")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("mac_runner.py stop", result.stderr)
        self.assertEqual(self.log().count("sudo "), 1)
        self.assertNotIn("tart delete", self.log())

    def test_remove_says_first_what_it_deletes(self):
        self.whole("set_up")
        with self.list.open("a") as names:
            names.write(f"{PREPARED}\n")
        said = self.whole("take_away", STUCK="1").stdout
        self.assertLess(said.index(IMAGE), said.index("password") if "password" in said else len(said))
        self.assertIn(PREPARED, said)

    def test_remove_a_second_time(self):
        self.whole("set_up")
        self.whole("take_away")
        before = self.log()
        result = self.bash("take_away")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("nothing to remove", result.stdout)
        self.assertEqual(self.log(), before)

    def test_remove_takes_an_image_from_an_older_config(self):
        old = "ghcr.io/cirruslabs/older@sha256:" + "1" * 64
        self.assertEqual(self.whole(f"image() {{ echo {old}; }}\nset_up").returncode, 0)
        self.assertEqual(self.whole("set_up").returncode, 0)
        self.assertEqual(self.list.read_text().split(), [old, IMAGE])
        result = self.whole("take_away")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.list.read_text(), "")

    def test_the_callers_tart_home_is_ignored(self):
        other = self.folder / "other"
        self.assertEqual(self.whole("set_up", TART_HOME=str(other)).returncode, 0)
        self.assertEqual(self.list.read_text(), IMAGE + "\n")
        self.assertEqual(self.whole("take_away", TART_HOME=str(other)).returncode, 0)
        self.assertEqual(self.list.read_text(), "")
        self.assertFalse(other.exists())

    def test_a_tart_folder_that_someone_deleted_is_gone(self):
        self.whole("set_up")
        self.home.rename(self.folder / "elsewhere")
        result = self.whole("take_away")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(self.home.exists())
        self.assertFalse(self.support.exists())

    def test_a_tart_folder_that_links_to_nothing_stops_removal(self):
        self.whole("set_up")
        self.home.rename(self.folder / "disk")
        self.home.symlink_to(self.folder / "unplugged")
        result = self.whole("take_away")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("links to", result.stderr)
        self.assertTrue(self.support.exists())
        self.assertEqual(self.log().count("sudo "), 1)

    def test_the_record_goes_before_the_tools(self):
        self.whole("set_up")
        result = self.whole('rm() { case "$*" in "-rf $support") return 1;; esac; command rm "$@"; }\ntake_away')
        self.assertNotEqual(result.returncode, 0)
        self.assertTrue(self.support.exists())
        self.assertFalse((self.support / "made").exists())

    def test_remove_without_a_record_says_what_stays(self):
        self.support.mkdir()
        self.home.mkdir()
        self.list.write_text(IMAGE + "\n")
        result = self.whole("take_away")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("any image in", result.stdout)
        self.assertEqual(self.list.read_text(), IMAGE + "\n")

    def test_an_image_that_was_already_there_goes_too(self):
        self.cached.mkdir(parents=True)
        (self.cached / "config.json").touch()
        self.list.write_text(IMAGE + "\n")
        self.assertEqual(self.whole("set_up").returncode, 0)
        self.assertNotIn("tart pull", self.log())
        self.assertEqual(self.whole("take_away").returncode, 0)
        self.assertEqual(self.list.read_text(), "")

    def test_the_image_is_recorded_before_it_is_pulled(self):
        self.whole("set_up", NO_PULL="1")
        self.assertIn(IMAGE, (self.support / "made").read_text())
        self.support.joinpath("made").unlink()
        (self.support / "made").mkdir()   # so that nothing can be written to it
        pulls = self.log().count("tart pull")
        self.assertNotEqual(self.whole("set_up").returncode, 0)
        self.assertEqual(self.log().count("tart pull"), pulls)

    def test_no_temporary_files(self):
        # Bash writes each here-document and here-string to one; on a full disk that fails without a word.
        self.assertNotIn("<<", (HERE / "setup.sh").read_text())

    def test_a_record_that_cannot_be_read_stops_everything(self):
        self.whole("set_up")
        result = self.whole('cat() { case "$*" in *made*) return 1;; esac; command cat "$@"; }\ntake_away')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("tart delete", self.log())
        self.assertEqual(self.log().count("sudo "), 1)

    def test_an_exclusion_from_before_stays(self):
        self.home.mkdir()
        (self.home / "excluded").touch()
        self.assertEqual(self.whole("set_up").returncode, 0)
        self.assertEqual(self.whole("take_away").returncode, 0)
        self.assertTrue((self.home / "excluded").exists())

    def test_an_exclusion_that_stays_is_said(self):
        self.whole("set_up")
        for trouble in ("NO_REMOVE", "NO_TMUTIL"):
            result = self.whole("take_away", **{trouble: "1"})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Time Machine", result.stderr)
        self.assertEqual(self.whole("take_away").returncode, 0)   # the record is still there for the next try

    def test_remove_without_tart(self):
        self.whole("set_up")
        subprocess.run(["rm", "-rf", *self.support.glob("tart-*")], check=True)
        result = self.whole("take_away")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Tart isn't", result.stderr)

    def test_a_tart_that_cannot_list_stops_everything(self):
        self.whole("set_up")
        result = self.whole("take_away", DEAF="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("tart delete", self.log())
        self.assertEqual(self.log().count("sudo "), 1)

    def test_a_delete_that_did_not_work_is_an_error(self):
        self.whole("set_up")
        result = self.whole("take_away", STUCK="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(f"{IMAGE} is still here", result.stderr)
        self.assertTrue(self.support.exists())   # Tart is still needed for the next try


class Config(unittest.TestCase):
    def test_every_download_is_pinned(self):
        for name in ("runner", "tart", "softnet"):
            self.assertRegex(CONFIG[name]["sha256"], r"^[0-9a-f]{64}$")
            self.assertIn(CONFIG[name]["version"], CONFIG[name]["url"])
        self.assertRegex(CONFIG["softnet"]["binary_sha256"], r"^[0-9a-f]{64}$")
        self.assertRegex(CONFIG["image"]["digest"], r"^sha256:[0-9a-f]{64}$")


if __name__ == "__main__":
    unittest.main()
