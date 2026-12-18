#!/usr/bin/env bash
set -u

LAB_DIR="${HOME}/quota_lab"
CHUNK_MB="${CHUNK_MB:-100}"
# Safety cap (20 x 100 MiB = 2 GiB) in case someone runs this with a larger $HOME quota
MAX_CHUNKS="${MAX_CHUNKS:-20}"

TARGETS=(
  "${LAB_DIR}/project_alpha/raw"
  "${LAB_DIR}/.cache/pip/http"
  "${LAB_DIR}/old_backups"
  "${LAB_DIR}/project_alpha/logs"
)

for dir in "${TARGETS[@]}"; do
  mkdir -p "${dir}" || {
    echo "Cannot create ${dir} (home directory may already be full)."
    exit 1
  }
done

err_file="$(mktemp /tmp/quota_lab.XXXXXX)"
trap 'rm -f "${err_file}"' EXIT

i=1
while [ "${i}" -le "${MAX_CHUNKS}" ]; do
  dir="${TARGETS[$(( (i - 1) % ${#TARGETS[@]} ))]}"
  out="${dir}/chunk_$(printf '%02d' "${i}").dat"

  echo "Writing chunk ${i} (${CHUNK_MB} MiB) -> ${out}"
  if ! dd if=/dev/zero of="${out}" bs=1M count="${CHUNK_MB}" conv=fdatasync status=none 2>"${err_file}"; then
    echo "Stopped at chunk ${i}: $(tr '\n' ' ' < "${err_file}")"
    break
  fi

  i=$((i + 1))
done

# Optional: reclaim the last partial file if you want ~10–100 MiB of breathing room
# for tab completion or VS Code Remote SSH during the exercise.
if [ "${KEEP_HEADROOM:-0}" = "1" ] && [ -n "${out:-}" ] && [ -f "${out}" ]; then
  echo "Removing last partial chunk (${out}) to leave breathing room."
  rm -f "${out}"
fi

echo ""
echo "Current /home quota:"
/usr/bin/quota -s -f /home