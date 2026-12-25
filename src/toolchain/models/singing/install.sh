#!/usr/bin/env bash
# [SINGING-MODELS] Fetch what the singing adapters need, at pinned versions, into ~/.cache/perception/models (or PERCEPTION_MODELS).
#   install.sh          the user's own voice, stock voices and the measuring tools (about 1.2 GB)
#   install.sh soulx    SoulX-Singer as well (2.8 GB more)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
home=${PERCEPTION_MODELS:-$HOME/.cache/perception/models}
mkdir -p "$home/singing/nltk/corpora" "$home/singing/nltk/taggers" "$home/singing/kokoro" "$home/singing/charsiu"

fetch() { # <url> <file> <sha256>
  if [ ! -f "$2" ] || ! echo "$3  $2" | shasum -a 256 -c - >/dev/null 2>&1; then
    curl -fsSL --retry 4 -o "$2.part" "$1"
    echo "$3  $2.part" | shasum -a 256 -c - >/dev/null || { echo "$1 is not the file it was" >&2; exit 1; }
    mv "$2.part" "$2"
  fi
}

[ -x "$home/singing/env/bin/python" ] || uv venv --quiet --python 3.12 "$home/singing/env"
# Linux takes PyTorch's CPU build unless TORCH_INDEX says otherwise: the default one brings gigabytes of CUDA.
if [ "$(uname)" = Linux ]; then
  uv pip install --quiet --python "$home/singing/env/bin/python" --index-url "${TORCH_INDEX:-https://download.pytorch.org/whl/cpu}" torch==2.6.0 torchaudio==2.6.0
fi
uv pip install --quiet --python "$home/singing/env/bin/python" -r "$here/requirements.txt"

words=https://raw.githubusercontent.com/nltk/nltk_data/gh-pages/packages
fetch "$words/corpora/cmudict.zip" "$home/singing/nltk/corpora/cmudict.zip" d07cca47fd72ad32ea9d8ad1219f85301eeaf4568f8b6b73747506a71fb5afd6
fetch "$words/taggers/averaged_perceptron_tagger.zip" "$home/singing/nltk/taggers/averaged_perceptron_tagger.zip" e1f13cf2532daadfd6f3bc481a49859f0b8ea6432ccdcd83e6a49a5f19008de9
fetch "$words/taggers/averaged_perceptron_tagger_eng.zip" "$home/singing/nltk/taggers/averaged_perceptron_tagger_eng.zip" 6025f530624335c67d6547d44757b357b4e79bae030a0383e9887a92c1718f0b
for name in corpora/cmudict taggers/averaged_perceptron_tagger taggers/averaged_perceptron_tagger_eng; do
  unzip -qo "$home/singing/nltk/$name.zip" -d "$home/singing/nltk/$(dirname "$name")"
done
kokoro=https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0
fetch "$kokoro/kokoro-v1.0.onnx" "$home/singing/kokoro/kokoro-v1.0.onnx" 7d5df8ecf7d4b1878015a32686053fd0eebe2bc377234608764cc0ef3636a6c5
fetch "$kokoro/voices-v1.0.bin" "$home/singing/kokoro/voices-v1.0.bin" bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d
hub=https://huggingface.co
fetch "$hub/charsiu/en_w2v2_fc_10ms/resolve/e9bf8dd314313fc57f6e4d0b5425bde4bbeac80f/pytorch_model.bin" "$home/singing/charsiu/pytorch_model.bin" 6dc8a18422db7c22e951d5f72dc2afc267b942eb0b8459ac6dcc0cf412536de1
fetch "$hub/charsiu/en_w2v2_fc_10ms/resolve/e9bf8dd314313fc57f6e4d0b5425bde4bbeac80f/config.json" "$home/singing/charsiu/config.json" 7406aa4f917267640865688aa62f2337664a3abb9a49a2f204d932b53aeb6cb7

if [ "${1:-}" = soulx ]; then
  code=81aeb3ae772c70093c3de74dc23c92d983801ae4
  mkdir -p "$home/soulx-singer"
  if [ "$(git -C "$home/soulx-singer/code" rev-parse HEAD 2>/dev/null)" != "$code" ]; then
    rm -rf "$home/soulx-singer/code"
    git init --quiet "$home/soulx-singer/code"
    git -C "$home/soulx-singer/code" fetch --quiet --depth 1 https://github.com/Soul-AILab/SoulX-Singer "$code"
    git -C "$home/soulx-singer/code" checkout --quiet FETCH_HEAD
  fi
  weights=$hub/Soul-AILab/SoulX-Singer/resolve/cf49f10c9f3938f3bdb7caa5df38e183b46f06cf
  fetch "$weights/model.pt" "$home/soulx-singer/model.pt" 447eaf41f91a6b6659d55e9ec3c9b809221724fb8592aebaec35a23751a5b500
  fetch "$weights/config.yaml" "$home/soulx-singer/config.yaml" d164c978dde6f57e1075bc21ef5f9b7b27895267f35b735cebe863418492be38
fi
echo "The singing models are in $home."
