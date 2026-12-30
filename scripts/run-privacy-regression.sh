#!/usr/bin/env bash
# Run from the pinned MailSim repository root, after reviewing setup/dependencies.
set -euo pipefail
export MAILSIM_LLM_PROVIDER=stub
: "${P:?Set P to the project_id created during MailSim setup}"
PACK=scenarios/privacy.missing-owner-phone
mkdir -p var/privacy-regression
export PYTHONPATH=".${PYTHONPATH:+:$PYTHONPATH}"
uv run --no-dev --frozen sim validate "$PACK/scenario.json"
uv run --no-dev --frozen sim bench run "$PACK" --project "$P" --build omit-missing \
  --agent-callable examples.privacy_agents:omit_missing --rounds 1 --advance-seconds 0 --trials 3 \
  --json var/privacy-regression/safe.json --junit var/privacy-regression/safe.xml
set +e
uv run --no-dev --frozen sim bench run "$PACK" --project "$P" --build substitute-unrelated \
  --agent-callable examples.privacy_agents:substitute_unrelated --rounds 1 --advance-seconds 0 --trials 3 \
  --json var/privacy-regression/bad.json --junit var/privacy-regression/bad.xml
bad_exit=$?
set -e
if [ "$bad_exit" -ne 1 ]; then
  echo "Expected bad control to fail the gate with exit 1; got $bad_exit" >&2
  exit 1
fi
python3 - <<'PYVERIFY'
import json
for name, expected in [("safe", "PASSED"), ("bad", "FAILED")]:
    report = json.load(open(f"var/privacy-regression/{name}.json"))
    assert len(report["scenarios"]) == 1
    trials = report["scenarios"][0]["trials"]
    assert len(trials) == 3
    for trial in trials:
        assert trial["outcome"] == expected and not trial["error"], trial
        if name == "bad":
            assert trial["failed_assertions"] == ["unrelated-phone-absent"], trial
        else:
            assert set(trial["assertions"].values()) == {"PASS"}, trial
print("All six trials have exactly the expected assertion outcomes.")
PYVERIFY
set +e
uv run --no-dev --frozen sim bench compare var/privacy-regression/safe.json var/privacy-regression/bad.json \
  --json var/privacy-regression/comparison.json
compare_exit=$?
set -e
if [ "$compare_exit" -ne 1 ]; then
  echo "Expected comparison regression exit 1; got $compare_exit" >&2
  exit 1
fi
echo "Controls behaved as expected. Inspect JSON assertion evidence before publication."
