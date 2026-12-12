#!/bin/bash
# Builds and tests one sample, or every sample in Tuist/ and Bazel/ when no name is given:
#
#     scripts/test-sample.sh [SampleName]
#
# A sample in Bazel/ is tested with `bazel test //...` (see test_bazel_sample below).
#
# Runs through mise (`mise run test [SampleName]`), which provides the pinned Tuist and
# passes CUCUMBER_SWIFT_PATH on to the manifests. For each Tuist sample it generates the
# project, then runs every test plan in the sample's scheme, or the scheme's tests if it
# has no test plans. A test plan passes when every failed test is one the sample fails
# on purpose (see expected_failures below), and the sample's default test plan fails each
# of those, so a sample that stops showing its failure is caught too. A test plan that runs
# in parallel (see parallel_plans below) must also use more than one worker, and run as
# many tests as the sample's default test plan.
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
results_dir="${RESULTS_DIR:-$repo_root/build/results}"
mkdir -p "$results_dir"

# Scenarios a sample fails on purpose, one per line, as written in its feature file.
expected_failures() {
  case "$1" in
    TestNavigator) echo "Apply a discount code" ;;
  esac
}

# Test plans that run a sample's scenarios with Xcode's parallel testing, one per line. The
# sample's other test plans run the same scenarios one after another, so every test plan
# must run the same number of tests: a scenario that a parallel run drops or runs twice
# changes the count. A parallel test plan must also run its tests in more than one worker.
parallel_plans() {
  case "$1" in
    ParallelTesting) echo "Parallel" ;;
  esac
}

# The mutation scores a sample's README and docs give, one per line: the tags that
# `swift run cucumberswift-cli mutation-test --tags` runs, then the score line it must print. A sample with
# scores also runs the command for each line, so the sample can't drift from its docs.
mutation_scores() {
  case "$1" in
    MutationTesting)
      echo "before 85.7% (12 of 14 mutants detected)"
      echo "after 100.0% (14 of 14 mutants detected)"
      ;;
  esac
}

# The app that a sample's UI tests launch, which the sample's coverage scores must include, as the name of its folder in
# the run's manifest. A sample with one has its tests' CucumberSwift coverage files written to the test runner's
# container, and the script then checks that the scores include the app's code (see check_process_coverage below).
process_app() {
  case "$1" in
    UITestCoverage) echo "Greeter.app" ;;
  esac
}

# Lowercase letters and digits only, so a scenario matches its test whether test names
# are readable ("Checkout › Apply a discount code") or camel case ("ApplyADiscountCode").
normalize() {
  tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9\n'
}

# Reads a field from a result bundle's summary (the JSON from xcresulttool):
# "count" prints how many tests ran, "failed" the failed tests' identifiers, one per line.
summary_field() {
  python3 -c 'import json, sys
summary = json.loads(sys.argv[2])
if sys.argv[1] == "count":
    print(summary.get("totalTestCount", 0))
else:
    print("\n".join(sorted({f["testIdentifierString"] for f in summary.get("testFailures", [])})))' "$1" "$2"
}

# Counts the tests in a result bundle's "<Feature> › Coverage scores" suites (the JSON from
# `xcresulttool get test-results tests`). CucumberSwift adds them when the tests are built
# with code coverage, which a parallel test plan's runner doesn't measure, so a test plan's
# count leaves them out.
coverage_count() {
  python3 -c 'import json, sys
def count(nodes, in_coverage=False):
    total = 0
    for node in nodes:
        if node.get("nodeType") == "Test Case":
            total += in_coverage
        else:
            total += count(node.get("children", []),
                           in_coverage or (node.get("nodeType") == "Test Suite" and node.get("name", "").endswith("Coverage scores")))
    return total
print(count(json.loads(sys.argv[1]).get("testNodes", [])))' "$1"
}

# Checks the manifest of the sample's last run: the app's binary is in it, and every scenario ran the app's code, which
# the Background's steps ran too, and two scenarios ran the same code, so the redundancy has something to find. Passing the
# environment through `xcodebuild` as TEST_RUNNER_* variables reaches the test runner.
check_process_coverage() {
  local label=$1 app=$2 coverage_dir=$3 log=$4
  local manifest
  manifest=$(ls -t "$coverage_dir"/run-*/manifest.json 2>/dev/null | head -1 || true)
  if [ -z "$manifest" ]; then
    echo "::error::$label: CucumberSwift wrote no manifest to $coverage_dir"
    return 1
  fi
  if ! grep -Eq 'CucumberSwift coverage: [^:]+: [1-9][0-9]*% of the code its scenarios ran' "$log"; then
    echo "::error::$label: the log has no line that says the scenarios ran any of the app's code"
    # What CucumberSwift read: the raw profiles that the app wrote, and the binaries in the manifest.
    ls -laR "$(dirname "$manifest")" || true
    echo "The app's LLVM_PROFILE_FILE:"
    grep -o 'LLVM_PROFILE_FILE=[^ ]*' "${app_environment:-/dev/null}" | sort -u || true
    python3 -c 'import json, sys; print("\n".join(b["path"] for b in json.load(open(sys.argv[1]))["binaries"]))' "$manifest" || true
    return 1
  fi
  python3 - "$manifest" "$app" <<'PYTHON'
import json, sys
manifest = json.load(open(sys.argv[1]))
app = sys.argv[2]
problems = []
if not any("/" + app + "/" in binary["path"] for binary in manifest["binaries"]):
    problems.append("no binary in the manifest is inside " + app + ": " + ", ".join(b["path"] for b in manifest["binaries"]))
scenarios = manifest["scenarios"]
if not scenarios:
    problems.append("the manifest has no scenario")
steps = []
for scenario in scenarios:
    coverage = scenario.get("coverage") or {}
    if not coverage.get("regions"):
        problems.append(scenario["name"] + " ran none of the app's code")
    if not coverage.get("backgroundRegions"):
        problems.append(scenario["name"] + ": the Background's steps ran none of the app's code")
    signature = sorted(sorted(step["regions"]) for step in coverage.get("steps", []) if step["regions"])
    if not signature:
        problems.append(scenario["name"] + ": its steps after the Background ran none of the app's code")
    steps.append(signature)
# Two scenarios that ran nothing after the Background have the same empty signature, which isn't the same code.
signatures = [json.dumps(s) for s in steps if s]
if len(signatures) == len(set(signatures)):
    problems.append("no two scenarios ran the same code, but two of them should")
for problem in problems:
    print("::error::" + problem)
sys.exit(1 if problems else 0)
PYTHON
}

test_sample() {
  local sample=$1
  local dir="$repo_root/Tuist/$sample"
  local status=0
  echo "::group::$sample: generate"
  # set -e does not apply here: the function runs as `test_sample … || overall=1`. So each
  # step that can fail returns or sets status itself, rather than test a stale project.
  # TUIST_DEVELOPER_DIR, when set, is the Xcode that generates the project, for when the Xcode
  # that builds and tests it (DEVELOPER_DIR) is older than the pinned Tuist supports.
  local generate=(tuist generate --no-open --path "$dir")
  [ -z "${TUIST_DEVELOPER_DIR:-}" ] || generate=(env DEVELOPER_DIR="$TUIST_DEVELOPER_DIR" "${generate[@]}")
  if ! "${generate[@]}"; then
    echo "::endgroup::"
    echo "::error::$sample: tuist generate failed"
    return 1
  fi
  echo "::endgroup::"

  local plans_json plans
  if ! plans_json=$(xcodebuild -showTestPlans -project "$dir/$sample.xcodeproj" -scheme "$sample" -json); then
    echo "::error::$sample: could not read the scheme's test plans; see xcodebuild's output above"
    return 1
  fi
  plans=$(python3 -c 'import json, sys; print(" ".join(p["name"] for p in json.load(sys.stdin)["testPlans"] or []))' <<<"$plans_json")
  [ -n "$plans" ] || plans="-"

  # A sample with mutation scores turns mutation testing on when an earlier run left its report, and
  # that report may be for other scenarios. Its tests run without one, as in a fresh checkout; the
  # mutation-test runs at the end write a new one.
  [ -z "$(mutation_scores "$sample")" ] || rm -rf "$dir/.build/mutation-testing"

  local expected parallel
  expected=$(expected_failures "$sample")
  parallel=$(parallel_plans "$sample")
  local first_plan=true first_total=""
  local plan
  for plan in $plans; do
    local label="$sample"
    [ "$plan" = "-" ] || label="$sample ($plan)"
    local bundle="$results_dir/$sample-$plan.xcresult"
    local log="$results_dir/$sample-$plan.log"
    local plan_args=()
    [ "$plan" = "-" ] || plan_args=(-testPlan "$plan")
    rm -rf "$bundle"

    echo "::group::$label: test"
    local xcodebuild_status=0
    local app coverage_dir
    app=$(process_app "$sample")
    coverage_dir="$results_dir/$sample-$plan-coverage"
    if [ -n "$app" ]; then
      # A UI test's runner is sandboxed and writes only inside its own container, so its CucumberSwift coverage files
      # go to the container's temporary folder, which is named after the runner's bundle ID.
      coverage_dir="$HOME/Library/Containers/org.cucumberswift.samples.${app%.app}UITests.xctrunner/Data/tmp/$sample-$plan-coverage"
    fi
    rm -rf "$coverage_dir"
    if [ -n "$app" ]; then
      export TEST_RUNNER_CUCUMBER_COVERAGE_PATH="$coverage_dir"
    else
      unset TEST_RUNNER_CUCUMBER_COVERAGE_PATH
    fi
    # Records the app's environment while it runs, to show the LLVM_PROFILE_FILE that the app was launched with.
    local sampler=""
    if [ -n "$app" ]; then
      app_environment="$results_dir/$sample-$plan-app-environment.txt"
      : > "$app_environment"
      ( while true; do ps eww -ax -o command | grep "[${app:0:1}]${app:1}/Contents/MacOS/" | head -1 >> "$app_environment"; sleep 0.5; done ) &
      sampler=$!
    fi
    # -skipMacroValidation and -skipPackagePluginValidation: Xcode asks before it runs a
    # package's macros or plugins the first time, and xcodebuild cannot ask, so it would refuse
    # to build a sample that uses them. Every sample uses the CucumberSwiftLint plugin.
    xcodebuild test -project "$dir/$sample.xcodeproj" -scheme "$sample" ${plan_args[@]+"${plan_args[@]}"} \
      -destination 'platform=macOS' -skipMacroValidation -skipPackagePluginValidation -resultBundlePath "$bundle" 2>&1 | tee "$log" || xcodebuild_status=$?
    echo "::endgroup::"
    [ -z "$sampler" ] || kill "$sampler" 2>/dev/null || true

    if [ -n "$app" ] && ! check_process_coverage "$label" "$app" "$coverage_dir" "$log"; then
      status=1
    fi

    # The samples stay clean, so a warning from CucumberSwiftLint fails the sample. It prints
    # them under its build step, "Checking feature files in <target>", which ends at a blank line.
    local lint_warnings
    lint_warnings=$(awk '/^PhaseScriptExecution Checking\\ feature\\ files\\ in/ { checking = 1; next }
      checking && /^$/ { checking = 0 }
      checking && /: warning: / { print }' "$log")
    if [ -n "$lint_warnings" ]; then
      echo "::error::$label: CucumberSwiftLint reported warnings:"$'\n'"$lint_warnings"
      status=1
    fi

    if [ ! -d "$bundle" ]; then
      echo "::error::$label: xcodebuild exited with $xcodebuild_status and left no test results"
      status=1
      continue
    fi

    local summary failed total
    if ! summary=$(xcrun xcresulttool get test-results summary --path "$bundle"); then
      echo "::error::$label: could not read the test results"
      status=1
      continue
    fi
    if ! failed=$(summary_field failed "$summary") || ! total=$(summary_field count "$summary") ||
      ! [[ "$total" =~ ^[0-9]+$ ]]; then
      echo "::error::$label: could not read the test results"
      status=1
      continue
    fi
    if [ "$total" -eq 0 ]; then
      echo "::error::$label: no tests ran"
      status=1
    fi
    if [ -n "$parallel" ]; then
      local tests coverage
      if ! tests=$(xcrun xcresulttool get test-results tests --path "$bundle") ||
        ! coverage=$(coverage_count "$tests") || ! [[ "$coverage" =~ ^[0-9]+$ ]]; then
        echo "::error::$label: could not read the test results"
        status=1
        continue
      fi
      total=$((total - coverage))
      if [ -z "$first_total" ]; then
        first_total=$total
      elif [ "$total" -ne "$first_total" ]; then
        echo "::error::$label: ran $total tests, but the default test plan ran $first_total"
        status=1
      fi
      if grep -qxF "$plan" <<<"$parallel"; then
        # xcodebuild names each worker process: "started on 'My Mac - xctest (12345)'".
        local workers
        workers=$(grep -oE "started on '[^']*\([0-9]+\)'" "$log" | sort -u | wc -l | tr -d ' ')
        if [ "$workers" -lt 2 ]; then
          echo "::error::$label: ran its tests in $workers worker(s); a parallel test plan should use more than one"
          status=1
        else
          echo "$label: ran its tests in $workers workers"
        fi
      fi
    fi
    local unexpected=""
    local test_id
    while IFS= read -r test_id; do
      [ -n "$test_id" ] || continue
      local normalized_id
      normalized_id=$(normalize <<<"$test_id")
      local known=false
      local scenario
      while IFS= read -r scenario; do
        [ -n "$scenario" ] || continue
        if [[ "$normalized_id" == *"$(normalize <<<"$scenario")"* ]]; then known=true; fi
      done <<<"$expected"
      $known || unexpected+="$test_id"$'\n'
    done <<<"$failed"

    if [ -n "$unexpected" ]; then
      echo "::error::$label: unexpected failures:"$'\n'"$unexpected"
      status=1
    elif [ "$xcodebuild_status" -ne 0 ] && [ -z "$failed" ]; then
      echo "::error::$label: xcodebuild exited with $xcodebuild_status, but no test failed"
      status=1
    fi

    if $first_plan; then
      local normalized_failed
      normalized_failed=$(normalize <<<"$failed")
      while IFS= read -r scenario; do
        [ -n "$scenario" ] || continue
        if [[ "$normalized_failed" != *"$(normalize <<<"$scenario")"* ]]; then
          echo "::error::$label: \"$scenario\" should fail on purpose, but did not"
          status=1
        fi
      done <<<"$expected"
    fi
    first_plan=false
    [ "$status" -ne 0 ] || echo "$label: passed${failed:+, failing only where it fails on purpose}"
  done

  local tags score
  while read -r tags score; do
    [ -n "$tags" ] || continue
    local mutation_log="$results_dir/$sample-mutation-$tags.log"
    echo "::group::$sample: mutation-test --tags $tags"
    local mutation_status=0
    (cd "$dir" && swift run cucumberswift-cli mutation-test --tags "$tags") 2>&1 | tee "$mutation_log" || mutation_status=$?
    echo "::endgroup::"
    if [ "$mutation_status" -ne 0 ]; then
      echo "::error::$sample: mutation-test --tags $tags exited with $mutation_status"
      status=1
    elif ! grep -qxF "Mutation score: $score" "$mutation_log"; then
      echo "::error::$sample: mutation-test --tags $tags should print \"Mutation score: $score\", but printed: $(grep -m1 '^Mutation score:' "$mutation_log")"
      status=1
    else
      echo "$sample: mutation-test --tags $tags scored $score"
    fi
  done <<<"$(mutation_scores "$sample")"
  return "$status"
}

# A sample in Bazel/: runs every test target in its module with Bazelisk (`bazel`), which
# runs the Bazel version in the sample's .bazelversion. With CUCUMBER_SWIFT_PATH set, the
# cucumberswift module comes from that checkout instead of the git_override in
# MODULE.bazel. A test target passes when Bazel reports it passed and it ran at least one
# test: a bundle with no Features folder runs no scenario and still passes.
#
# An iOS test runs on a simulator of the newest iOS runtime installed. rules_apple otherwise
# looks for the runtime of the Xcode's SDK, which a machine need not have: the macos-15 image
# has no iOS 18.4 runtime for Xcode 16.3, and a runtime updated on its own (26.3.1 for
# Xcode 26.2's SDK) doesn't match either.
test_bazel_sample() {
  local sample=$1
  local dir="$repo_root/Bazel/$sample"
  local status=0
  local override=()
  [ -z "${CUCUMBER_SWIFT_PATH:-}" ] || override=(--override_module=cucumberswift="$CUCUMBER_SWIFT_PATH")
  local runtime
  runtime=$(xcrun simctl list runtimes -j 2>/dev/null | python3 -c 'import json, sys
runtimes = [r["version"] for r in json.load(sys.stdin)["runtimes"] if r.get("platform") == "iOS" and r.get("isAvailable")]
print(max(runtimes, key=lambda v: [int(p) for p in v.split(".")]) if runtimes else "")' || true)
  local test_args=()
  [ -z "$runtime" ] || test_args=(--ios_simulator_version="$runtime")

  echo "::group::$sample: test"
  local bazel_status=0
  (cd "$dir" && bazel test //... ${override[@]+"${override[@]}"} ${test_args[@]+"${test_args[@]}"}) 2>&1 | tee "$results_dir/$sample.log" || bazel_status=$?
  echo "::endgroup::"
  if [ "$bazel_status" -ne 0 ]; then
    echo "::error::$sample: bazel test exited with $bazel_status"
    status=1
  fi

  local targets
  if ! targets=$(cd "$dir" && bazel query 'tests(//...)' ${override[@]+"${override[@]}"} 2>>"$results_dir/$sample.log") || [ -z "$targets" ]; then
    echo "::error::$sample: could not list its test targets; see $results_dir/$sample.log"
    return 1
  fi
  local testlogs
  if ! testlogs=$(cd "$dir" && bazel info bazel-testlogs ${override[@]+"${override[@]}"} 2>>"$results_dir/$sample.log"); then
    echo "::error::$sample: could not find its test logs; see $results_dir/$sample.log"
    return 1
  fi
  local target
  for target in $targets; do
    local name=${target#//:}
    # XCTest's last summary line counts every test in the bundle ("All tests").
    local count
    count=$(grep -Eo 'Executed [0-9]+ tests?' "$testlogs/$name/test.log" 2>/dev/null | tail -1 | grep -Eo '[0-9]+' || true)
    if [ "${count:-0}" -eq 0 ]; then
      echo "::error::$sample ($name): no tests ran"
      status=1
    else
      echo "$sample ($name): ran $count tests"
    fi
  done
  [ "$status" -ne 0 ] || echo "$sample: passed"
  return "$status"
}

samples=("$@")
if [ ${#samples[@]} -eq 0 ] || [ -z "${samples[0]}" ]; then
  samples=()
  for dir in "$repo_root"/Tuist/*/ "$repo_root"/Bazel/*/; do
    [ -d "$dir" ] && samples+=("$(basename "$dir")")
  done
fi

overall=0
for sample in "${samples[@]}"; do
  if [ -f "$repo_root/Bazel/$sample/MODULE.bazel" ]; then
    test_bazel_sample "$sample" || overall=1
  else
    test_sample "$sample" || overall=1
  fi
done
exit "$overall"
