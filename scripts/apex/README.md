# Post-refresh Apex scripts

Used by the PHOCS post-refresh runbook (commands are in the runbook). All scripts are safe to re-run. `OK` means done; `WARNING`, `MISSING` or `FAILED` means action is needed.

## PostRefresh-1-AssignUserAccess.apex (Section 1, Steps 1 & 2)

Creates the Deployment, PHOCS and ALR data load users (System Administrator), then assigns their PSGs and public groups. The Deployment User also gets the Developer role.

- **Before:** deploy the Developer role and set `EMAIL`. Run it as your own user. Welcome emails go to `EMAIL`.
- **Usernames:** `EMAIL.<suffix>.<sandbox>`, e.g. `name@org.com.deploymentuser.st`.
- **Inactive user:** not re-activated unless you set `REACTIVATE_INACTIVE_USERS = true`.
- **`not found` warnings:** the component isn't in Prod yet. Re-run after the full deployment.
- **After:** set `EMAIL` back to `'<email>'` (don't commit it), then log in as the Deployment User.

## EHIS-5792-AssignGuestUserPSG.apex (Section 4, Step 6)

Assigns *PHOCS Services Guest User PSG* to the phocsservices guest user and checks the site member profiles. The PSG status must be `Updated`. If a member profile shows `MISSING`, add it manually.
