#!/usr/bin/env bash
# The install tier: runs the marked commands of a release tree's README.md, word for word, in that tree, and checks what
# they leave behind.
#
#   ci/install-tier.sh --tree <dir> [--down] [--no-bash | --stack | --rules | --adapter | --marker | --changes | --screen | --offline | --on-time | --dashboards | --settings | --demo | --bi | --tableau | --repeat | --decisions | --log | --second | --stops [figures|after-install ...] | --ipm [clean|hash|unreachable|manifest|loaded|other|unchecked|nobom|figures ...] | --rehearsal [docker|ipm]]
#
# --rehearsal [docker|ipm]  the rehearsal of the README install on a clean machine (ci/install-tier/rehearsal.sh): the README's blocks
#         run word for word and timed, one JSON record written to OCD_REHEARSAL_RECORD and a summary to GITHUB_STEP_SUMMARY. docker (the
#         default) installs the tree; ipm installs the package into a bare instance of the required image.
# --down  removes this tree's compose project, its volume and its built image at the end (and on failure). Only that project.
# The cases and the helpers are in ci/install-tier/: one file per case flag (default.sh when no case flag is given), each with the
# documentation of its case at its top, and lib.sh, which every case file sources (lib.sh sources license.sh, the license-unit helpers). This script reads the command line, makes the
# scratch folder and runs the one case file that the flags select.
# A stack that a case starts through ci/stack.sh may pass only on its second install attempt: ci/stack.sh then writes the first
# attempt's evidence to the file OCD_STACK_NOTES names (this script sets it to a file in the scratch folder), and the run ends with
# `FAIL install: a stack's install passed only on its second attempt`, the evidence, and exit 1 (lib.sh's cleanup).
# The install tier names each README-install tree's compose project from its folder's absolute path (readme-<folder>-<checksum>,
# written to the tree's .env by tree_env in ci/install-tier/lib.sh), so two lanes with folders of one name keep their own projects.
# It needs bash, Docker with Compose, curl and python3 (standard library, for JSON).
set -u

usage="usage: ci/install-tier.sh --tree <dir> [--down] [--no-bash | --stack | --rules | --adapter | --marker | --changes | --screen | --offline | --on-time | --dashboards | --settings | --demo | --bi | --tableau | --repeat | --decisions | --log | --second | --stops [figures|after-install ...] | --ipm [clean|hash|unreachable|manifest|loaded|other|unchecked|nobom|figures ...] | --rehearsal [docker|ipm]]"
tree=""
down=0
nobash=0
stacktier=0
rules=0
adapter=0
marker=0
changes=0
screen=0
offline=0
on_time=0
dashboards=0
settings=0
demo=0
bi=0
tableau=0
repeat=0
decisions=0
log=0
second=0
stops=0
stops_cases=""
ipm=0
ipm_cases=""
rehearsal=0
rehearsal_case=""
while [ $# -gt 0 ]; do
  case $1 in
    --tree)
      [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }
      tree=$2
      shift 2
      ;;
    --down)
      down=1
      shift
      ;;
    --no-bash)
      nobash=1
      shift
      ;;
    --stack)
      stacktier=1
      shift
      ;;
    --rules)
      rules=1
      shift
      ;;
    --adapter)
      adapter=1
      shift
      ;;
    --marker)
      marker=1
      shift
      ;;
    --changes)
      changes=1
      shift
      ;;
    --screen)
      screen=1
      shift
      ;;
    --offline)
      offline=1
      shift
      ;;
    --on-time)
      on_time=1
      shift
      ;;
    --dashboards)
      dashboards=1
      shift
      ;;
    --settings)
      settings=1
      shift
      ;;
    --demo)
      demo=1
      shift
      ;;
    --bi)
      bi=1
      shift
      ;;
    --tableau)
      tableau=1
      shift
      ;;
    --repeat)
      repeat=1
      shift
      ;;
    --decisions)
      decisions=1
      shift
      ;;
    --log)
      log=1
      shift
      ;;
    --second)
      second=1
      shift
      ;;
    --stops)
      stops=1
      shift
      ;;
    --ipm)
      ipm=1
      shift
      ;;
    --rehearsal)
      rehearsal=1
      shift
      ;;
    docker | ipm)
      if [ "$rehearsal" -eq 1 ] && [ -z "$rehearsal_case" ]; then
        rehearsal_case=$1
      else
        echo "$usage" >&2
        exit 2
      fi
      shift
      ;;
    clean | hash | unreachable | manifest | loaded | other | unchecked | nobom | figures | after-install)
      if [ "$ipm" -eq 1 ] && [ "$1" != after-install ]; then
        case " $ipm_cases " in
          *" $1 "*) ;;
          *) ipm_cases="$ipm_cases $1" ;;
        esac
      elif [ "$stops" -eq 1 ] && { [ "$1" = figures ] || [ "$1" = after-install ]; }; then
        case " $stops_cases " in
          *" $1 "*) ;;
          *) stops_cases="$stops_cases $1" ;;
        esac
      else
        echo "$usage" >&2
        exit 2
      fi
      shift
      ;;
    *)
      echo "$usage" >&2
      exit 2
      ;;
  esac
done
[ -n "$tree" ] || { echo "$usage" >&2; exit 2; }
[ -n "$ipm_cases" ] || ipm_cases=" clean hash unreachable manifest loaded other unchecked nobom figures"
[ -n "$stops_cases" ] || stops_cases=" figures after-install"
[ "$rehearsal" -eq 0 ] || [ -n "$rehearsal_case" ] || rehearsal_case=docker
tree=$(cd "$tree" 2>/dev/null && pwd) || { echo "install-tier: no such folder: $tree" >&2; exit 2; }
[ -f "$tree/README.md" ] || { echo "install-tier: $tree has no README.md" >&2; exit 2; }
[ $((nobash + stacktier + rules + adapter + marker + changes + screen + offline + on_time + dashboards + settings + demo + bi + tableau + repeat + decisions + log + second + stops + ipm + rehearsal)) -le 1 ] || { echo "$usage" >&2; exit 2; }
unset COMPOSE_PROJECT_NAME COMPOSE_PROFILES
stack="$(cd "$(dirname "$0")" && pwd)/stack.sh"
dataset_py="$(cd "$(dirname "$0")" && pwd)/dataset.py"
contract_py="$(cd "$(dirname "$0")" && pwd)/contract.py"

scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tier.XXXXXX") || exit 2
copy=""
custom=""
fails=0
projects=""

# ci/stack.sh appends here the first attempt's evidence whenever a stack that a case started needed a second install attempt (DW-596);
# lib.sh's cleanup prints it and fails the run.
OCD_STACK_NOTES="$scratch/stack-notes"
export OCD_STACK_NOTES
: > "$OCD_STACK_NOTES"

tier_dir="$(cd "$(dirname "$0")" && pwd)/install-tier"
if [ "$nobash" -eq 1 ]; then
  tier_case=no-bash
elif [ "$stacktier" -eq 1 ]; then
  tier_case=stack
elif [ "$rules" -eq 1 ]; then
  tier_case=rules
elif [ "$adapter" -eq 1 ]; then
  tier_case=adapter
elif [ "$marker" -eq 1 ]; then
  tier_case=marker
elif [ "$changes" -eq 1 ]; then
  tier_case=changes
elif [ "$screen" -eq 1 ]; then
  tier_case=screen
elif [ "$offline" -eq 1 ]; then
  tier_case=offline
elif [ "$on_time" -eq 1 ]; then
  tier_case=on-time
elif [ "$dashboards" -eq 1 ]; then
  tier_case=dashboards
elif [ "$settings" -eq 1 ]; then
  tier_case=settings
elif [ "$demo" -eq 1 ]; then
  tier_case=demo
elif [ "$bi" -eq 1 ]; then
  tier_case=bi
elif [ "$tableau" -eq 1 ]; then
  tier_case=tableau
elif [ "$repeat" -eq 1 ]; then
  tier_case=repeat
elif [ "$decisions" -eq 1 ]; then
  tier_case=decisions
elif [ "$log" -eq 1 ]; then
  tier_case=log
elif [ "$stops" -eq 1 ]; then
  tier_case=stops
elif [ "$ipm" -eq 1 ]; then
  tier_case=ipm
elif [ "$rehearsal" -eq 1 ]; then
  tier_case=rehearsal
elif [ "$second" -eq 1 ]; then
  tier_case=second
else
  tier_case=default
fi
. "$tier_dir/$tier_case.sh"
