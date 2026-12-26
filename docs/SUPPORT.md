# Lidless support

Lidless runs in the menu bar on macOS 13 or later. Look for the cup near
the clock. There is no Dock icon.

## Start and stop a session

Open the cup and choose **Set Up Sleep Access** if prompted. Approve the
macOS administrator request once. Choosing **Not Now** lets you return
later. You can skip notifications and still use timers.

Choose **30m** for a short session or **∞** to stay awake indefinitely.
To finish, choose **Off** and confirm **Normal sleep**. That status means
macOS is allowed to sleep. Other applications can still keep it awake.
**Sleep display now** turns off the screen only.

## Troubleshooting

**No cup or an older version opens.** Quit any running copy before switching
installations. Check Applications, your user Applications folder and
Homebrew. Launch the copy you intended to use. Opening a second copy
while the first is running can trigger a warning.

**Setup failed.** Retry from the cup. If an administrator manages your Mac,
or a permission file already exists, ask them to
[check the existing rule](SECURITY.md#existing-permissions).
Lidless leaves existing rules intact. Never paste passwords into an issue.

**A session stops or will not start.** Check the warning in the panel.
Battery guard intervenes below 20% when unplugged. Connect power or let
the Mac cool if it reports heat. If another tool disabled sleep, restore
its setting first. Avoid running multiple sleep utilities at once.

**A watched app quit.** The watch follows the selected running instance.
Select it again after reopening it. **Stop watching** clears the watch.
Choose **Off** as well to end awake mode.

**The Mac stays awake after a crash.** Relaunch Lidless, choose **Off**
and verify **Normal sleep**. If that fails, follow the
[recovery instructions](SECURITY.md#restore-normal-sleep). Keep the Mac
ventilated until you have confirmed the result.

## Install or update

Quit Lidless before replacing it. For an installation without Terminal,
open the [latest DMG](https://github.com/Anuj-er/Lidless/releases/latest),
drag Lidless into Applications and eject the disk. The app in the v2.1.1 DMG is
ad-hoc signed and has no Apple notarization. Verify its source and read
[Apple’s guidance](https://support.apple.com/en-us/102445) if macOS blocks it.
The [first-launch walkthrough](../README.md#first-launch) shows the steps.

For Homebrew, use `brew update && brew upgrade lidless` and open the app
from the Homebrew installation. See the
[installation guide](../README.md#installation) for all options.

## Remove Lidless and local data

1. Turn off **Launch at login** in Lidless Settings. Choose **Off**,
   confirm **Normal sleep** and quit all copies. If recovery is pending,
   [restore sleep](SECURITY.md#restore-normal-sleep) before removing any files.
2. For the DMG, move Lidless from Applications to the Trash. For Homebrew,
   use `brew uninstall lidless`. For a source installation, run
   `./scripts/uninstall.sh` from the source folder. That script requests
   normal sleep system-wide before removing the user Applications copy.
3. After removing the last copy, ask an administrator to
   [revoke the sleep permission](SECURITY.md#remove-access). Removing the
   application does not revoke this permission.
4. To erase preferences and the weekly counter, run
   `defaults delete com.anuj.lidless` in Terminal as your own user.
   This resets all Lidless copies for that account. If the domain does
   not exist, there are no preferences there to clear.
5. In Finder choose **Go → Go to Folder** and enter
   `~/Library/Application Support/com.anuj.lidless/`. If the folder
   exists and contains only Lidless files, move it to the Trash.
   If you see an `awake` marker, recheck normal sleep before proceeding.
   Clear any remaining alerts in Notification Center. Backups, downloads
   and older app archives are separate.

## Contact and bug reports

For ordinary bugs, [search existing issues](https://github.com/Anuj-er/Lidless/issues)
or [open a report](https://github.com/Anuj-er/Lidless/issues/new/choose).
Include the app and macOS versions, chip, installation method, steps,
expected result and actual result. Crop screenshots to remove personal
details. Issues and attachments are public.

For **security vulnerabilities**, [submit a private report](https://github.com/Anuj-er/Lidless/security/advisories/new).
For **privacy questions**, use the contact details
on [Anuj Kumar’s GitHub profile](https://github.com/Anuj-er).
Keep sensitive reports out of public issues. See the
[security guide](SECURITY.md#reporting-a-vulnerability) and
[privacy policy](PRIVACY.md).
