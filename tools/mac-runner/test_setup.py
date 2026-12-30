# SPDX-License-Identifier: MPL-2.0
"""setup.sh, with its folders moved to a scratch one and sudo, curl and Tart replaced."""
import hashlib, json, plistlib, subprocess, sys, tempfile, unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONFIG = json.loads((HERE / "config.json").read_text())
IMAGE = f"{CONFIG['image']['name']}@{CONFIG['image']['digest']}"
MAC = unittest.skipUnless(sys.platform == "darwin", "macOS's own plist tools")
SOFTNET = {"DHCPLeaseTimeSecs": 600, "dhcp_ignore_client_identifier": True}


class Setup(unittest.TestCase):
    def setUp(self):
        self.folder = Path(tempfile.mkdtemp())
        self.root, self.support = self.folder / "root", self.folder / "support"
        self.settings = self.folder / "sharing.plist"
        self.binary = self.folder / "softnet"
        self.binary.write_text("softnet itself")
        self.sum = hashlib.sha256(b"softnet itself").hexdigest()

    # install without the owner, which only root can set. The fake Tart keeps its list in a file.
    FAKES = """
install() { local rest=(); while [ $# -gt 0 ]; do case $1 in -o|-g) shift 2;; *) rest+=("$1"); shift;; esac; done; command install "${rest[@]}"; }
trusted() { [ -d "$1" ]; }
tmutil() { echo "tmutil $*" >> "$FOLDER/log"; }
sudo() { echo "sudo $*" >> "$FOLDER/log"; [ -z "$NO_SUDO" ] || return 1; }
give_rights() { echo "rights $*" >> "$FOLDER/log"; }
"""
    TART = """#!/bin/bash
echo "tart $* prune=$TART_NO_AUTO_PRUNE" >> "$FOLDER/log"; case $1 in
  list) cat "$FOLDER/list" 2>/dev/null; [ -z "$DEAF" ];;
  pull) echo "$2" >> "$FOLDER/list";;
  delete) [ -n "$STUCK" ] || { grep -v -x -F -- "$2" "$FOLDER/list" > "$FOLDER/l"; mv "$FOLDER/l" "$FOLDER/list"; };; esac
"""

    def bash(self, script, **env):
        setup = (f'source "{HERE}/setup.sh"\nroot_folder="{self.root}"; support="{self.support}"; settings="{self.settings}"; '
                 f'tart_home="{self.folder}/tart-home"\n' + self.FAKES)
        return subprocess.run(["/bin/bash", "-c", setup + script], capture_output=True, text=True, timeout=30,
                              env={"PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": str(self.folder), "FOLDER": str(self.folder),
                                   "NO_SUDO": "", "STUCK": "", "DEAF": "", **env})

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
        with (self.folder / "list").open("a") as names:
            names.write("forge-mac-prepared-forge-ios\nsomeone-elses\n")
        result = self.whole("take_away")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.folder / "list").read_text(), "someone-elses\n")
        self.assertFalse(self.support.exists())
        self.assertIn("tmutil removeexclusion", self.log())

    def test_remove_refuses_while_a_run_has_a_copy(self):
        self.whole("set_up")
        with (self.folder / "list").open("a") as names:
            names.write("forge-mac-0123\n")
        result = self.whole("take_away")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("mac_runner.py stop", result.stderr)
        self.assertEqual(self.log().count("sudo "), 1)
        self.assertNotIn("tart delete", self.log())

    def test_remove_without_tart(self):
        (self.folder / "tart-home/cache").mkdir(parents=True)
        self.assertEqual(self.whole("take_away").returncode, 0)
        (self.folder / "tart-home/cache/OCIs").mkdir()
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
        self.assertIn(IMAGE, result.stderr)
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
