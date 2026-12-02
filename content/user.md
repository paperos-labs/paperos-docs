---
weight: 1550
title: User
---

# User

User routes return what workspaces have sent or shared with the signed-in
user, rather than the data of one org, so they take no `org_id` and their
paths start with `/api/user/` rather than `/api/v1/`. Each returns a bare JSON
array (`[]` when there is nothing) with no wrapper, no paging, and no
guaranteed order.

Call these routes with a **PaperOS ID token**. Your backend gets one by
exchanging the gate's token at the same endpoint PaperOS uses internally for
org routes:

> `POST /api/authn/access_token`

```shell
export PAPEROS_ID_TOKEN="$(
    curl -X POST "${PAPEROS_BASE_URL}/api/authn/access_token" \
        -H "Authorization: Bearer ${PAPEROS_TOKEN}" \
        -H "Content-Type: application/json" \
        --data-raw '{}' |
        jq -r .id_token
)"
```

```javascript
var url = `${paperBase}/api/authn/access_token`;
var resp = await fetch(url, {
   method: "POST",
   headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
   },
   body: "{}",
});
var { id_token: idToken } = await resp.json();
```

> Example Response:

```json
{
   "id_token": "<ID_TOKEN>",
   "access_token": "<ACCESS_TOKEN>"
}
```

Send the gate's token as the Bearer token and an empty JSON body, `{}`. Other
body fields change what the exchange does, so send none. Use the returned
`id_token` as the Bearer token for the routes below; you don't need the
`access_token`.

- **Exchange on every request**, from the token in that request's header. The
  ID token stays valid for 24 hours whether or not the user is still signed
  in, so treat it like the gate's token: keep it in your backend, and don't
  cache, store, or log it.
- **Partner-app tokens don't work here.** These routes are for apps behind the
  PaperOS SSO gate. A token from a registered partner integration gets
  `404 USER_NOT_FOUND`.

| Status | `code`           | Meaning and what to do                                                                             |
| ------ | ---------------- | -------------------------------------------------------------------------------------------------- |
| 401    | `E_DEVELOPER`    | The exchange got no `Bearer` token.                                                                |
| 401    | `UNAUTHORIZED`   | A User route got no token.                                                                         |
| 422    | `E_DEVELOPER`    | A User route got a header other than exactly `Bearer <token>`; `Bearer` is case-sensitive.         |
| 400    | `MALFORMED_JWT`  | The Bearer value is not a token.                                                                   |
| 401    | `INVALID_JWT`    | The token has expired or was not accepted. Return 401 to your frontend so the user signs in again. |
| 404    | `USER_NOT_FOUND` | The token does not belong to a PaperOS user, for example a partner-app token.                      |

Rely on `status`, `code`, and `message`. Some error bodies repeat the token you
sent, so don't log them as they are.

## List User Documents

> `GET /api/user/document`

```shell
curl "${PAPEROS_BASE_URL}/api/user/document" \
    -H "Authorization: Bearer ${PAPEROS_ID_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/user/document`;
var resp = await fetch(url, {
   headers: { Authorization: `Bearer ${idToken}` },
});
var documents = await resp.json();
```

> Example Response (abridged):

```json
[
   {
      "id": 4821,
      "filename": "Subscription Agreement - Jane Doe.pdf",
      "box_file_id": "1000000000001",
      "sent_timestamp": "2026-01-02T03:04:05.000Z",
      "completed_timestamp": "2026-01-03T04:05:06.000Z",
      "status": "document.completed",
      "account_id": 97,
      "pub_id": "doc_p6a290bsjjqmkfk1",
      "account": { "name": "Example Fund I, LP", "id": 97 },
      "recipients": [
         {
            "email": "john@example.com",
            "first_name": "John",
            "id": 9002,
            "last_name": "Roe",
            "signed": 1
         }
      ]
   },
   {
      "id": 4907,
      "filename": "2025 Schedule K-1 - Jane Doe.pdf",
      "box_file_id": "1000000000002",
      "sent_timestamp": null,
      "completed_timestamp": null,
      "status": null,
      "account_id": 97,
      "pub_id": "doc_p6a290bsjjqmkfk2",
      "account": { "name": "Example Fund I, LP", "id": 97 }
   }
]
```

Lists the documents sent to the signed-in user for signature or shared with
them by email, across all workspaces.

- The path is singular: `/api/user/document`.
- `account` is the workspace the document belongs to, or `null`. `account_id`
  and `account.id` are internal numeric IDs, not `org_...` IDs.
- `status` is the signature status, such as `document.sent` or
  `document.completed`, and `null` for a document never sent for signature.
  Expect other values too.
- `recipients[]` appears only on documents the user signs. Other signers have
  `id`, `email`, `first_name`, `last_name`, and `signed` (`0` or `1`). The
  user's own entries carry more fields, including signing credentials; don't
  store or log them.
- The same document can appear more than once. Keep the first by `id`.
- This list has no download links.

## List User Rooms

> `GET /api/user/rooms`

```shell
curl "${PAPEROS_BASE_URL}/api/user/rooms" \
    -H "Authorization: Bearer ${PAPEROS_ID_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/user/rooms`;
var resp = await fetch(url, {
   headers: { Authorization: `Bearer ${idToken}` },
});
var rooms = await resp.json();
```

> Example Response:

```json
[
   {
      "id": "1234567890",
      "company": "Example Fund I, LP",
      "label": "Example Fund I Investor Portal",
      "data_access_code": "svr_...",
      "created_at": "2026-01-15T17:30:00.000Z",
      "updated_at": "2026-02-01T09:12:45.000Z",
      "type": "report",
      "status": "Active",
      "partner": null,
      "codes": ["rp_..."]
   }
]
```

Lists the rooms shared with the signed-in user, across all workspaces. A room
is a space where a workspace shares documents and data with people outside it.

- A room is listed while it is open and the user either holds a current access
  code for it or has visited it. Belonging to the workspace alone does not list
  its rooms.
- `id` is a string. `company` is the name of the workspace that owns the room;
  no org ID is returned.
- `label` is the room's name. `type` and `status` are free-form text; `null`
  and `""` both mean not set.
- `partner` is `null` or the partner linked to the room.
- `data_access_code` (the room's shared code) and `codes` (the user's own
  codes) can open the room. Treat them as credentials: keep them in your
  backend and don't log them.

## List User Reports

> `GET /api/user/report`

```shell
curl "${PAPEROS_BASE_URL}/api/user/report" \
    -H "Authorization: Bearer ${PAPEROS_ID_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/user/report`;
var resp = await fetch(url, {
   headers: { Authorization: `Bearer ${idToken}` },
});
var reports = await resp.json();
```

> Example Response (abridged):

```json
[
   {
      "shared_report_id": 31,
      "id": 1234,
      "question_label": "Capital Statements",
      "account": {
         "id": 97,
         "pub_id": "org_01ewdxxpvgg2y19pbtbyddtvv8",
         "name": "Example Fund I, LP"
      },
      "json": {
         "feature_types": [
            { "feature_type_id": 2001, "feature_name": "Investor" },
            { "feature_type_id": 2002, "feature_name": "Email" }
         ]
      },
      "resourceListData": {
         "5501": [
            {
               "resource_id": 5501,
               "resource": "Jane Doe",
               "feature_type_id": 2001,
               "feature_type": "string",
               "value": "Jane Doe"
            },
            {
               "resource_id": 5501,
               "resource": "Jane Doe",
               "feature_type_id": 2002,
               "feature_type": "string",
               "value": "jane@example.com"
            }
         ]
      }
   }
]
```

Lists the reports that workspaces have shared with the signed-in user, with
only the user's own rows.

- A report is listed when a record in that workspace has the user's primary
  email in its email field. Workspace membership is not required.
- `shared_report_id` identifies the share. `id` identifies the report
  definition and can repeat across workspaces. `question_label` is the
  report's display name.
- `account` is the workspace that shared the report. Use its `name` and
  `pub_id` (`org_...`); its other fields are internal.
- Columns are `json.feature_types[]`, each with a `feature_type_id` and a label,
  `feature_name`. Rows are the values of `resourceListData`, keyed by record
  ID; each row is a list of cells. Match a cell to its column by
  `feature_type_id`; a missing cell means no value. `value` is a string or
  `null`, and `resource` is the record's name.
- A report can come back with no rows (`resourceListData: {}`). Skip it.
- Cells of document columns carry an `exchange_token`, a short-lived credential
  for that file. Keep it in your backend.
