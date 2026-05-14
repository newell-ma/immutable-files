-- @immutable
-- Once this file is committed, the pre-commit/pre-push/CI layers will block
-- any further modification, rename, or deletion. The marker uses SQL's native
-- line-comment syntax (`--`) so the file remains valid SQL.

CREATE TABLE audit_log (
    id          BIGINT       PRIMARY KEY,
    actor       VARCHAR(255) NOT NULL,
    action      VARCHAR(64)  NOT NULL,
    occurred_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);
-- demonstrating bypass-by-admin via PR
