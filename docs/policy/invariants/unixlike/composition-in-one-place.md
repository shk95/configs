id: unixlike/composition-in-one-place
statement: The environment entry point selects the base classes for each target and context. Each optional integration declares its selection rules. A feature module contributes to classes without naming a host or forcing another class's decision.
rationale: AGENTS.md § Goal and authority
enforced-by: tool unixlike/tool/checks/composition
enforced-by: fixture unixlike/tool/checks/composition-test
enforced-by: fixture unixlike/tool/checks/flake-test

The composition check scans feature modules for host output names and forced
option priorities. It permits `mkDefault`. Review conditions on identity
values separately because a module can legitimately read the selected account.
Host API fixtures evaluate the resulting modules for CLI and graphical hosts.
