# config

`project_config` is the single source of names and rules for the pipeline: catalog, schemas, volume paths, source file names with their expected record counts and byte sizes, the valid timestamp window, the Unknown key (-1), and helpers that write to the ops tables (`log_check`, `log_run`).

Every notebook runs it first with `%run ../config/project_config`, because serverless compute does not keep variables between sessions. To run the project in another workspace, change only `CATALOG`.