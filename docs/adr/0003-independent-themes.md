# Keep boot and login themes independent

This supersedes the administrator fallback and implicit desktop matching in [ADR 0002](0002-desktop-ownership.md). Only an explicit complete set carries a boot choice into a specific login theme and account. A standalone boot draws from standalone login themes with a blank account, so adding artwork never silently selects an administrator.
