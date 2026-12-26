# Lidless privacy policy

Updated 26 December 2026 · Maintained by [Anuj Kumar](https://github.com/Anuj-er)

**Lidless works offline.** The v2.1.1 DMG and Homebrew app have no account,
advertising, analytics, crash reporting service or automatic update checks.
Lidless does not send your settings, activity or list of apps to the maintainer.
The project does not sell personal data or use it for targeted advertising.

## What stays on your Mac

**Power and display.** Lidless reads the system sleep setting, power source,
battery level, thermal state, lid and display state, and Reduce Motion setting.
It uses these readings to run sessions, manage battery and heat protections
and animate the menu icon. When dimming is enabled, it can temporarily keep
the previous brightness in memory to restore it when the lid opens.

**Running apps.** To populate **Watch an app**, Lidless lists running desktop
apps. It keeps the selected app’s name and process ID in memory to detect when
it quits. It does not inspect document contents or save an app history.
A local notification can name the app that quit. Other alerts can show
a timer deadline or a system error. Hide previews or turn off Lidless alerts
in **System Settings → Notifications** if others can see your screen.

**Preferences and shortcuts.** Lidless stores the selected shortcut, battery
guard, sound and dimming choices, whether setup was offered, and a weekly awake
total and week start in macOS preferences. It listens for a new shortcut in
its own window during recording and registers the chosen combination with
macOS. It does not log what you type. The displayed total resets each week.
The last saved total can remain on disk until replaced or cleared.

**Sleep access.** If you approve setup, macOS handles administrator
authentication. Lidless never receives your password. Setup puts your
numeric user ID in a system permission rule. Any process running under that
account can then turn system sleep on or off without a password.
The rule survives quitting or deleting the app. See
[how sleep access works](SECURITY.md#permission-boundary).

**Recovery.** Lidless uses a lock file and a small marker in
`~/Library/Application Support/com.anuj.lidless/`. The marker tells the
recovery helper to check sleep after an interruption. Lidless removes it
after confirming normal sleep. The lock file may remain between launches.
macOS manages login items, notifications, diagnostics and backups separately.

## When information leaves your Mac

**Downloads and links.** Opening a release, support or other external link
uses your browser. GitHub and its delivery providers can receive request
information such as your IP address and browser details. Homebrew has its
own installation and analytics settings. See the
[GitHub privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement)
and [Homebrew analytics controls](https://docs.brew.sh/Analytics).

**Builds with an updater.** Only builds that include Sparkle offer
**Check for Updates**. A manual check or enabled automatic checks contact
GitHub for release information and may download an update. These requests
can expose your IP address and software version information to the host.
Automatic checks default to off in a fresh configuration. You can turn
them off in Lidless Settings.

**Support.** A GitHub issue is public, including your username and anything
you attach. [Private vulnerability reports](SECURITY.md#reporting-a-vulnerability)
go to the repository’s security team through GitHub. A private message goes to the maintainer through the service
you choose. The maintainer uses the information you provide to respond,
investigate and resolve the report. Issues can remain visible after closing.
Your service provider may retain copies under its own policies. Share only
what is necessary and never post passwords or permission files.

## Your choices and requests

You can decline setup, turn off login and notifications, or
[remove local data and sleep access](SUPPORT.md#remove-lidless-and-local-data).
The maintainer cannot access or erase files on your Mac remotely.

For a privacy question or a request to access, correct or delete information
you sent, use the private contact details on
[Anuj Kumar’s GitHub profile](https://github.com/Anuj-er). Include the issue
link or date of your message. For copies controlled by GitHub, use
[GitHub’s privacy request process](https://support.github.com/contact/privacy).
Available rights depend on where you live.

Changes to data handling will be reflected in the
[current policy](https://github.com/Anuj-er/Lidless/blob/main/docs/PRIVACY.md)
and its updated date.
