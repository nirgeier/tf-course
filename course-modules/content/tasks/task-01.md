# Detect a broken Service target

## Before you start
Finish writing the child module and test file in Labs 01-05. Run the
commands in the lab terminal with `MODULES_WORKSPACE` set. No cluster is
needed; the solution makes a scratch copy of the files you wrote.

## Exercises
1. Run the module tests and record the three passing runs.
2. Change `target_port` to a name the nginx container does not expose.
3. Re-run the tests, identify the failed assertion, and restore the setting.

## Goal
Explain what the mock caught and what still needs to be verified with live HTTP.

## Solution

### Run the passing tests in a scratch root

```bash
TEST_ROOT=$(mktemp -d)
mkdir "$TEST_ROOT/tests"
cp "$MODULES_WORKSPACE"/module/{main.tf,outputs.tf,variables.tf,versions.tf} "$TEST_ROOT/"
cp "$MODULES_WORKSPACE/module/tests/nginx.tftest.hcl" "$TEST_ROOT/tests/"
cd "$TEST_ROOT"
terraform init -backend=false
terraform test
```

Expect three passing runs. If the baseline fails, fix it before
introducing the deliberate mistake.

### Break only the Service target

```bash
cp main.tf main.tf.correct
sed 's/target_port = "http"/target_port = "wrong"/' main.tf.correct > main.tf
terraform test
```

Expect a nonzero exit status and a failure in `service_selects_nginx_pods`
saying the Service must target the Deployment's named HTTP port. The
Deployment still exposes `http`, not `wrong`.

### Restore the correct file

```bash
mv main.tf.correct main.tf
terraform test
cd "$MODULES_WORKSPACE"
```

Expect all three tests to pass again. This checks the configuration wiring,
not whether a real Pod becomes ready or serves HTTP.
