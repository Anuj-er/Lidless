# Security

Lidless runs entirely on your Mac. It makes no network calls, collects
no analytics, and stores only its own settings locally.

The installer adds one narrowly-scoped sudoers rule so the app can run
`/usr/bin/pmset` without a password prompt:

```
your-username ALL=(root) NOPASSWD: /usr/bin/pmset
```

That rule allows only `pmset`, nothing else. `uninstall.sh` removes it.

Found a security issue? Open a GitHub issue or contact the maintainer
through the profile linked from the repository.
