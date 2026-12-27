# Managed accounts

A managed account (`users.kind = 'managed'`) belongs to a club or to Rézoléo itself, not to a person.

Its manager, a regular person logging in with their own account, can see its profile, invoices and Wi-Fi password,
and manage its machines (within the usual machine limit). There is at most one manager per account.

Admins create managed accounts from the users list and edit them from their page, including changing the manager.
An account can stay without manager.

Use a contact email that nobody logs in with: emails are unique, so that person could not log in anymore.

Its username is `~` followed by lowercase letters, digits or dashes (e.g. `~rezoleo`), so it can never take the
username of an SSO user.

A managed account never has an `oidc_id`, and only managed accounts have a manager.
The [account sync](./sync_accounts.md) ignores them.
