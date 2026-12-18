# Sourced by the actions' steps (action.sh), not an action itself.
#
# capture <var> <script> [args...]: runs the script with bash and stores its
# stdout in <var>. The script's stderr goes to a temp file and is replayed on
# stdout, where the runner turns ::error:: and ::warning:: lines into
# annotations. If the script fails, the step exits 1 once that replay is done,
# so a step that writes its result only after `capture` writes nothing: inside
# an echo's argument the script's exit status would be lost, and the step would
# write an empty result.

capture() {
  local _capture_messages _capture_result _capture_status=0
  _capture_messages=$(mktemp)
  _capture_result=$(bash "${@:2}" 2>"$_capture_messages") || _capture_status=$?
  cat "$_capture_messages"
  rm -f "$_capture_messages"
  [ "$_capture_status" -eq 0 ] || exit 1
  printf -v "$1" '%s' "$_capture_result"
}
