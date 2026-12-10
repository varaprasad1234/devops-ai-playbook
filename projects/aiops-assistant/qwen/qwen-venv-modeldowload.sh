python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -U huggingface_hub
hf download Qwen/Qwen2.5-0.5B-Instruct \
  --local-dir ./Qwen2.5-0.5B-Instruct
sleep 5
ls -lh Qwen2.5-0.5B-Instruct/
du -sh Qwen2.5-0.5B-Instruct/
