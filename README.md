# abapGit Agent conflict test fixtures

Dedicated fixtures for `npm run test:conflict` and the conflict-detection group in `npm run test:all` in [I045696/abapgit-agent](https://github.tools.sap/I045696/abapgit-agent).

## Objects

Install only this bundle in `$ABGAGT_CF_TEST` (separate from the existing pull-test package):

| Object | Purpose |
|---|---|
| `ZCL_ABGAGT_CI_CF_STATE` | Dedicated class with a version-returning method |
| `ZIF_ABGAGT_CI_CF_STATE` | Dedicated interface with a version constant |
| `ZABGAGT_CI_CF_STATE` | Canonical three-field table, no business data |
| `ZCL_ABGAGT_CI_CF_EDIT` | Scoped SAP-edit helper for the dedicated class |

`ZCL_ABGAGT_CI_CF_EDIT` changes only the class fixture's `GET_VERSION` method. It checks the package, development authorization and source marker, and never writes checkpoint records. Its execution requires explicit authorization; do not run it against unknown objects.

## Refs

| Ref | State |
|---|---|
| `main` / `test/conflict-command-base` | Healthy BASE source and canonical table XML |
| `test/conflict-command-git` | GIT class/interface versions |
| `test/conflict-command-partial` | PARTIAL interface plus a class deliberately referencing a nonexistent type |

The partial ref is deliberately invalid and must not be used for initial installation. It tests real interface-success/class-failure activation and failed-class checkpoint preservation.

## Execution and cleanup

Configure `testRepos.conflict` with this repository's URL. Provision and verify the BASE bundle before running tests; the runner must reject missing or unknown fixture identities rather than overwrite them.

The six scenarios cover unchanged source/XML, Git-only changes, SAP-only changes, both-sides changes, explicit owned-fixture replacement and partial-success checkpoints. A seventh result verifies finally cleanup back to BASE. The runner uses only these dedicated fixtures, structured CLI outcomes and read-only checkpoint inspection.

All Jenkins jobs that activate this backend or mutate these fixture objects must use the shared `abapgit-agent-ci-fixtures` lock. A separate Git repository does not isolate SAP objects, and local executions must not overlap Jenkins/native runs. No business-object changes, checkpoint reset, CTS operations or object drops are required.
