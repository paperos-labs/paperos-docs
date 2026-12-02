---
weight: 1000
title: Quickstart
---

# Introduction

The **PaperOS Developer API** lets your app read and write the data in a PaperOS
organization (a "workspace"): pull reports such as capital statements and
investor lists, submit forms such as statements built from bank or accounting exports,
add and update records, and keep your own database in sync. It also lists what
workspaces have sent or shared with the signed-in user: documents, rooms, and
shared reports.

This quickstart covers the common jobs. The [full API reference](/reference/)
documents everything else (OIDC clients, workflows, and more).

## Choose an integration

- **App behind the PaperOS SSO gate:** follow the SSO examples on this page.
  The gate supplies the signed-in user's token to your backend.
- **App with its own login, hosted anywhere:** use a registered application and
  its client ID and secret. Follow [Partner Integrations](/reference/#partner-integrations)
  to register, request admin setup, find linked accounts, and obtain workspace
  tokens. Deploying with PaperOS is optional for this path.

Developers can use the documented HTTP endpoints directly. Agents can connect to
the [PaperOS deploy MCP server](https://deploy.onpaper.co/mcp) and read the same
workflow through its `get_paperos_api_integration_guide` tool with
`topic: "partner-integration"`, then use its registration, setup/status,
linked-account, and workspace-token tools. The optional
[integration dashboard](/reference/#register-through-the-dashboard) offers
registration, setup requests/status, and linked-user JSON export. Admin setup
remains a manual step whichever entry point you use.
Check the partner guide's limitations and verification notes before using the
integration.

<aside class="notice">
<strong>New:</strong> Reports, Form uploads, and the org access-token exchange
are new and live on <strong>staging</strong> (<code>staging.paperos.dev</code>)
first. Build against staging; they will reach production afterwards.
</aside>

## What counts as the Developer API

| Path                                                        | What it is                                                                                                                        |
| ----------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| `/api/v1/*`                                                 | **Org routes**: one org's data, plus registration. Stable, documented, use them.                                                  |
| `/api/user/document`, `/api/user/rooms`, `/api/user/report` | **User routes**: what workspaces have sent or shared with the signed-in user. Documented, use them. See <a href="#user">User</a>. |
| `POST /api/authn/access_token`                              | The exchange that gets the ID token the User routes take. See <a href="#user">User</a>.                                           |
| `/api/public/*`                                             | Unauthenticated app routes used by the PaperOS UI. Not for you.                                                                   |
| Other `/api/*`                                              | Internal app routes used by the PaperOS UI, including other `/api/user/*` routes. Undocumented, changes.                          |

**How access is layered.** A user belongs to one or more workspaces (orgs), and
a workspace's data is available only to its members, through the org routes. A
workspace can also send or share specific items with a person by email or
access code: documents to sign, report rows, rooms. The User routes return those
items from every workspace, whether or not the user is a member. They are not a
combined view of the user's workspaces.

For PaperOS data, call the documented `/api/v1/*` routes and the routes under
<a href="#user">User</a>. The separate deploy
service also hosts the documented `/api/integrations/setup-request` workflow
and a read-only `/api/integrations/users` proxy for the dashboard;
these are separate from the PaperOS data endpoints. If you need an undocumented
internal data route, ask us to add it to the Developer API.

## How a typical integration looks

For the **SSO gate** path:

1. Your app is deployed on the PaperOS deploy platform, behind PaperOS SSO.
2. A signed-in user loads a page; the SSO gate forwards their **OAuth access
   token** to **your backend** in a request header.
3. Your backend sends that token to a Developer API URL naming the user's
   selected PaperOS workspace. PaperOS checks their access and obtains an
   account-scoped token internally. For the <a href="#user">User</a> routes,
   your backend first exchanges the token for an ID token and sends that
   instead.
4. The API returns the requested data, such as reports. Your backend returns
   only the data your UI needs and, if needed, stores it in your database.

The browser never sees the token, and never calls PaperOS directly.

# Base URLs

> Pick a base URL

```shell
# Staging (prototypes, test data)
export PAPEROS_BASE_URL='https://staging.paperos.dev'

# Production
# export PAPEROS_BASE_URL='https://app.paperos.com'
```

```javascript
// Staging (prototypes, test data):  https://staging.paperos.dev
// Production:                       https://app.paperos.com
var paperBase = process.env.PAPEROS_BASE_URL;
```

| Environment | Base URL                                                          |
| ----------- | ----------------------------------------------------------------- |
| Staging     | `https://staging.paperos.dev`                                     |
| Production  | `https://app.paperos.com` (or your organization's branded domain) |

Use **staging** while you build. Data on staging is test data. Keep the base
URL in an environment variable so switching to production is a config change,
not a code change.

Some organizations also have a sandbox, at an address like
`https://demo.example.c.paperos.net`. Use one only if PaperOS has given it to you.

# Authentication

The examples below use the SSO gate. Registered partner apps use
[client credentials and linked subjects](/reference/#partner-integrations)
instead; their users do not need to sign in through PaperOS SSO.

> Every PaperOS data request

```text
Authorization: Bearer <token>
```

> In your backend, the token arrives on each request from the SSO gate:

```javascript
// Express
var token = req.get("X-Auth-Request-Access-Token");

var resp = await fetch(`${paperBase}/api/v1/orgs?updated_since=0`, {
   headers: { Authorization: `Bearer ${token}` },
});
```

```shell
# For manual testing from a terminal, export a short-lived token you
# obtained yourself. Never commit it, log it, or paste it into chat.
export PAPEROS_TOKEN='xxxx.yyyy.zzzz'

curl "${PAPEROS_BASE_URL}/api/v1/orgs?updated_since=0" \
    -H "Authorization: Bearer ${PAPEROS_TOKEN}" |
    jq
```

When your app runs behind PaperOS SSO on the deploy platform, the SSO gate
forwards the signed-in user's **OAuth access token** to your app backend in the
**`X-Auth-Request-Access-Token`** request header. Read it, and pass it on as the
Bearer token. This identifies the user; it does **not** select a PaperOS workspace.

The gate does not forward the ID token or refresh token to your app. Your backend
does not need to convert the OAuth token into an ID token before using the
`/api/v1/*` routes. For the <a href="#user">User</a> routes, exchange it for an
ID token first.

## Which token is which?

| Token                                   | What it represents                                                                                                                              | Default lifetime |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| OAuth access token                      | The signed-in user in the OAuth flow. This is what the SSO gate forwards.                                                                       | 1 hour           |
| PaperOS ID token                        | The user's identity, without choosing an account. The <a href="#user">User</a> routes take it; org routes also accept it as a user token.       | 24 hours         |
| PaperOS access token without an account | Returned with the ID token by the exchange under <a href="#user">User</a>. It does not grant extra workspace access compared with the ID token. | 1 hour           |
| Account-scoped PaperOS access token     | A token containing a selected account after membership is checked.                                                                              | 1 hour           |

The response field name `access_token` alone does not tell you which of these
flows issued it. The token without an account still needs account scoping to
operate on workspace data, just like the ID token; the data API can perform that
step internally. None of these tokens grants membership the user does not have.

A refresh token renews the OAuth session. It is not an API bearer token and is
not forwarded to your app. The client-ID/client-secret authentication in the
[full reference](/reference/#authentication) is a separate integration model,
not a prerequisite for using the SSO gate's token.

<aside class="notice">
If your app was deployed before this header was added, re-enable the SSO gate
(deploy tool <code>set_app_sso_gate</code> with <code>enabled: true</code>) so
it starts forwarding the token.
</aside>

<span id="org-scoping-is-automatic"></span>

## Selecting a workspace

Use the original user-level token from the gate and put the selected workspace
in `/api/v1/orgs/{org_id}/...`. PaperOS checks membership and exchanges to an
account-scoped token internally before handling the request. You do not need to
make that exchange yourself. A PaperOS ID token follows the same user-level path.

Use a public org ID (`org_...`) returned by [`GET /api/v1/orgs`](#orgs). Here
**org**, **workspace**, and **account** refer to the PaperOS data context, not a
GitHub organization. `account_id` is its internal numeric ID. Numeric IDs are
accepted by some routes, but not consistently across the API.

### Data requests return data; token requests return tokens

| Request                                       | Response                                                                            |
| --------------------------------------------- | ----------------------------------------------------------------------------------- |
| `GET /api/v1/orgs/{org_id}/reports`           | The workspace's available reports.                                                  |
| `GET /api/v1/orgs/{org_id}/reports/{report}`  | The requested report's data.                                                        |
| `POST /api/v1/orgs/{org_id}/access-token`     | An account-scoped access token and metadata, **not** report data or an ID token.    |
| `POST /api/authn/access_token` with body `{}` | An ID token for the User routes, plus an access token you don't need. **Not** data. |

Putting an org ID in a reports URL does not turn the response into a token.
For org routes, token exchange is an internal step on the way to the report
data. See the [current limitations](#current-workspace-scoping-limitations)
before reusing an already account-scoped token.

## Token expiry

This section applies to tokens forwarded by the **SSO gate**. Partner apps
request replacement workspace tokens through their
[registered-client flow](/reference/#partner-workspace-tokens); they do not
send their users through the deploy gate to renew those tokens.

The gate's OAuth access token normally expires after **1 hour**. The gate is
configured to attempt session renewal on requests after about 55 minutes; this
is not a guarantee that every browser session renews successfully. So:

- read the header **on every request**; don't cache the token, or an ID token
  exchanged from it
- if PaperOS returns `401 UNAUTHORIZED` (missing, malformed, expired, or
  invalid token), return 401 to your frontend and send the user back through
  sign-in if session renewal fails; do not retry in an endless reload loop

Because you must not store the token, run syncs while handling a user request
(for example a "Sync now" button, or on page load).

## Security do's and don'ts

For the SSO gate flow described here:

**Do**

- call PaperOS only from your **backend**
- read the token from the request header per request
- use staging while building

**Don't**

- send the token to browser JavaScript, put it in cookies you set, or in URLs
- write the token to logs, error trackers, or your database
- store SSNs or EINs (reports mask them by default; leave it that way)

<span id="optional-org-bound-access-token"></span>

## Optional: account-scoped access token

> `POST /api/v1/orgs/{org_id}/access-token`

```shell
curl -X POST "${PAPEROS_BASE_URL}/api/v1/orgs/${org_id}/access-token" \
    -H "Authorization: Bearer ${PAPEROS_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/v1/orgs/${orgId}/access-token`;
var resp = await fetch(url, {
   method: "POST",
   headers: { Authorization: `Bearer ${token}` },
});
var orgToken = await resp.json();
```

> Example Response:

```json
{
   "access_token": "<ACCOUNT_ACCESS_TOKEN>",
   "token_type": "Bearer",
   "expires_in": 3600,
   "org_id": "org_01ewdxxpvgg2y19pbtbyddtvv8",
   "account_id": 97
}
```

The workspace is selected by the URL; no `account_id` body is needed. The
response includes only the account access token and metadata, **not** an
`id_token`. `expires_in` is the remaining lifetime, which can be less than 3600
if the server reuses an existing token.

You don't need this call for normal data requests with the gate's user token.
If you use it, send the resulting token only to URLs for the same workspace.
Keep it backend-only, never logged or stored. Do not treat its account claim as
a guarantee that it cannot be exchanged for another workspace the user can access.

## Current workspace-scoping limitations

Source review of the server's staging revision `f1ede6e07` on October 2, 2026
found these differences between endpoint families. These are documented
limitations, not fixes or a claim of live endpoint testing:

- **Records:** an already account-scoped token can retain its original account
  even when the URL names a different workspace. A request intended for B may
  read or write A. Use the original user-level token from the gate, or a token
  whose account matches the URL.
- **Reports, forms, and the access-token endpoint:** an already scoped token
  may be exchanged for the workspace in the URL if the user has access there.
  An account-scoped token is not an exclusive delegation boundary.
- **Get one org:** this route looks up the public `org_...` ID, unlike newer
  routes that also accept numeric account IDs. Use public IDs from List Orgs.

These differences do not remove the membership requirement. Do not rely on
cross-workspace token reuse behaving the same way across all endpoints.
