# Homepage login — December 14, 2026

The public Login link goes to https://app.huislaw.ai/signin. Confirm both identity providers and their callbacks in staging before releasing the link.

Password login is optional for existing users. Sign in through Google or Microsoft 365, then open Password within ten minutes to enroll or reset. One unique username per firm membership. Organization-restricted firms cannot use it. Reset replaces the credential generation, invalidating earlier password sessions. Users without their original provider must recover access through that provider.

## Release checklist

- Apply npm run migrate in staging with the migration role. Verify role permissions, deletion cascade and audit events. Configure proxy rate limits on sign-in and password actions and bound concurrent scrypt work. Set HUIS_PASSWORD_LOGIN=1 on the app only in staging. Unset to disable.
- Verify the app domain, OAuth callbacks, password setup and recovery, duplicate usernames, eight-attempt limit, disabled users, session revocation, firm restrictions and cross-firm isolation. Check desktop and mobile including keyboard navigation. Test failed logins and monitoring. Password sign-in alone does not enforce provider MFA. Review MFA requirements before production.
- Run repository typecheck, tests, build, dependency audit, QA and independent security review before merge. Update public security disclosures for password support before enabling.
