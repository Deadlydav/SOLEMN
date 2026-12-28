# session-admin

A small wrapper around `az rest` for managing authentication sessions in
Microsoft Graph.

## Usage

    bin/session-admin.sh list <user>
    bin/session-admin.sh revoke <user>
    bin/session-admin.sh issue <user>

Configuration lives in `config/settings.env`. The output format passed to
`az` is controlled by `AZ_OUTPUT_FORMAT`.
