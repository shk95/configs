# Roadmap

The public Unix-like provider owns the program and host APIs. Machine rollout
and installation are tracked by consumers. The original item numbers below
identify outstanding host work in the corresponding reports.

| Item | Deferred outcome | Dependency |
| --- | --- | --- |
| 9 | Install and verify the physical AMD desktop. | Consumer hardware and storage configuration |
| 11 | Verify installation and deployment on real machines. | Consumer installation targets, disks and deployment nodes |
| 12 | Verify a QEMU/KVM guest on the desktop. | Items 9 and 11 |
| 13 | Verify a Hyper-V guest. | Item 11 |

Use `tool/configs records --table work` for the repository's specs and reports.
