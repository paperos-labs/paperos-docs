---
weight: 1550
title: User
---

# User

User routes return what workspaces have sent or shared with the signed-in
user, rather than the data of one org, so they take no `org_id`. None has
paging or a guaranteed order.

| Route                        | Returns                                        |
| ---------------------------- | ---------------------------------------------- |
| `GET /api/v1/user/documents` | `{ "documents": [...] }`                       |
| `GET /api/user/rooms`        | a bare JSON array (`[]` when there is nothing) |
| `GET /api/user/shared-forms` | a bare JSON array (`[]` when there is nothing) |
| `GET /api/v1/user/reports`   | `{ "reports": [...] }`                         |

<aside class="notice">
The User routes are new. They reach <strong>staging</strong>
(<code>staging.paperos.dev</code>) first and production afterwards.
</aside>

Call these routes with the gate's token as the Bearer token, exactly like the
org routes. Your backend sends it as is; it does not exchange it or request
another token first.

- **Read the token on every request**, from that request's header, and keep it
  in your backend: don't cache, store, or log it.
- **These routes are for apps behind the PaperOS SSO gate.** Partner-app tokens
  aren't supported here; on the `/api/user` routes a token from a registered
  partner integration gets `404 USER_NOT_FOUND`.

The two `/api/v1/user` routes report a missing or rejected token like the org
routes do: see [Errors](#errors). The `/api/user` routes return:

| Status | `code`           | Meaning and what to do                                                                             |
| ------ | ---------------- | -------------------------------------------------------------------------------------------------- |
| 401    | `UNAUTHORIZED`   | A User route got no token.                                                                         |
| 422    | `E_DEVELOPER`    | A User route got a header other than exactly `Bearer <token>`; `Bearer` is case-sensitive.         |
| 400    | `MALFORMED_JWT`  | The Bearer value is not a token.                                                                   |
| 401    | `INVALID_JWT`    | The token has expired or was not accepted. Return 401 to your frontend so the user signs in again. |
| 404    | `USER_NOT_FOUND` | The token does not belong to a PaperOS user, for example a partner-app token.                      |

Rely on `status`, `code`, and `message`. Some error bodies repeat the token you
sent, so don't log them as they are.

## List User Documents

> `GET /api/v1/user/documents`

```shell
curl "${PAPEROS_BASE_URL}/api/v1/user/documents" \
    -H "Authorization: Bearer ${PAPEROS_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/v1/user/documents`;
var resp = await fetch(url, {
   headers: { Authorization: `Bearer ${token}` },
});
var { documents } = await resp.json();
```

> Example Response:

```json
{
   "documents": [
      {
         "pub_id": "doc_p6a290bsjjqmkfk1",
         "filename": "Subscription Agreement - Jane Doe.pdf",
         "status": "sent",
         "sent_at": "2026-01-02T03:04:05.000Z",
         "completed_at": null,
         "org": {
            "org_id": "org_01ewdxxpvgg2y19pbtbyddtvv8",
            "name": "Example Fund I, LP"
         },
         "url": "https://staging.paperos.dev/api/v1/_assets/documents/1000000000001/eyJ0eXAiOiJKV1Qi...",
         "signature_link": "https://...",
         "recipients": [
            { "name": "Jane Doe", "email": "jane@example.com", "signed": false },
            { "name": "John Roe", "email": "john@example.com", "signed": true }
         ]
      },
      {
         "pub_id": "doc_p6a290bsjjqmkfk2",
         "filename": "2025 Schedule K-1 - Jane Doe.pdf",
         "status": null,
         "sent_at": null,
         "completed_at": null,
         "org": {
            "org_id": "org_01ewdxxpvgg2y19pbtbyddtvv8",
            "name": "Example Fund I, LP"
         },
         "url": "https://staging.paperos.dev/api/v1/_assets/documents/1000000000002/eyJ0eXAiOiJKV1Qi...",
         "recipients": []
      }
   ]
}
```

Lists the documents sent to the signed-in user for signature or shared with
them by email, across all workspaces. Each document appears once, and deleted
documents are left out.

- `pub_id` (`doc_...`) is the document's ID. Store this.
- `status` is the signature status, such as `sent` or `completed`, and `null`
  for a document never sent for signature. Expect other values too.
- `sent_at` and `completed_at` are timestamps, or `null`.
- `org` is the workspace the document belongs to, as its `org_...` ID and
  name, or `null`.
- `url` is a **temporary** download link, and `""` when the document has no
  file. Don't store it; list again when you need a fresh link.
- `recipients[]` is the signers, each with `name`, `email`, and `signed`. It is
  `[]` on a document that was only shared by email.
- `signature_link` appears only while the signed-in user still has to sign. It
  is that user's own signing link: show it to no one else, and don't store or
  log it.

## List User Rooms

> `GET /api/user/rooms`

```shell
curl "${PAPEROS_BASE_URL}/api/user/rooms" \
    -H "Authorization: Bearer ${PAPEROS_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/user/rooms`;
var resp = await fetch(url, {
   headers: { Authorization: `Bearer ${token}` },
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

## List User Shared Forms

> `GET /api/user/shared-forms`

```shell
curl "${PAPEROS_BASE_URL}/api/user/shared-forms" \
    -H "Authorization: Bearer ${PAPEROS_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/user/shared-forms`;
var resp = await fetch(url, {
   headers: { Authorization: `Bearer ${token}` },
});
var sharedForms = await resp.json();
```

> Example Response:

```json
[
   {
      "id": "8842",
      "company": "Example Fund I, LP",
      "name": "Investor Questionnaire",
      "description": "Please confirm your details.",
      "state": "new",
      "type": "shared",
      "room_id": "1234567890",
      "access_code": "svf_...",
      "created_at": "2026-01-15T17:30:00.000Z"
   }
]
```

Lists the forms that workspaces have shared with the signed-in user to fill
in, across all workspaces. These are not the form submissions under
[Form Submissions](#form-submissions).

- A form is listed when any email on the user's account is among its
  recipients, whatever its state. Workspace membership is not required.
- `id` is a string. `company` is the name of the workspace that shared the
  form; no org ID is returned.
- `name` is the form's name. `description` can be `null` or empty.
- `state` is `new`, `viewed`, or `completed`.
- `type` is `shared` (the ordinary kind), `data_request`, or
  `persistent_instance` (a copy of an open form). Expect other values too.
- `room_id` is `null` or the ID of the form's room, the same IDs
  [List User Rooms](#list-user-rooms) returns.
- `access_code` can open the form. Treat it as a credential: keep it in your
  backend and don't log it.

## List User Reports

> `GET /api/v1/user/reports`

```shell
curl "${PAPEROS_BASE_URL}/api/v1/user/reports" \
    -H "Authorization: Bearer ${PAPEROS_TOKEN}" |
    jq
```

```javascript
var url = `${paperBase}/api/v1/user/reports`;
var resp = await fetch(url, {
   headers: { Authorization: `Bearer ${token}` },
});
var { reports } = await resp.json();
```

> Example Response:

```json
{
   "reports": [
      {
         "slug": "capital_statement_report",
         "name": "Capital Statements",
         "org": {
            "org_id": "org_01ewdxxpvgg2y19pbtbyddtvv8",
            "name": "Example Fund I, LP"
         },
         "columns": [
            { "key": "Investor", "type": "person_name" },
            { "key": "Email", "type": "email" },
            { "key": "SSN/EIN", "type": "social_security" },
            { "key": "Capital Statement Document", "type": "document" }
         ],
         "masked_columns": ["SSN/EIN"],
         "records": [
            {
               "record_id": "rec_0000000000p6a290bsjjqmkfk1",
               "fields": {
                  "Investor": "Jane Doe",
                  "Email": "jane@example.com",
                  "SSN/EIN": "***-**-6789",
                  "Capital Statement Document": "File Uploaded"
               }
            }
         ]
      }
   ]
}
```

Lists the reports that workspaces have shared with the signed-in user, with
only the user's own rows.

- A report is listed when a record in that workspace has the user's primary
  email in its email field. Workspace membership is not required.
- `slug` and `name` identify the report; `name` is its display name. `org` is
  the workspace that shared it, as its `org_...` ID and name, or `null`.
- `columns[]` lists the columns. `key` is the column's display label, and
  `fields` in each record is keyed by the same label.
- `records[]` holds the user's own rows. `record_id` (`rec_...`) is the public
  record ID. Values are strings, and `""` means no value.
- Document columns show `"File Uploaded"`, not a file.
- `masked_columns` lists the columns whose values are masked to the last 4
  characters.
- A report can come back with no rows (`records: []`). Skip it.
