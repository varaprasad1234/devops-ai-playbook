import os
import torch

from pathlib import Path
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from transformers import AutoTokenizer, AutoModelForCausalLM


MODEL_ID = "Qwen/Qwen2.5-0.5B-Instruct"

MODEL_PATH = os.getenv(
    "MODEL_PATH",
    "/models/Qwen2.5-0.5B-Instruct"
)

tokenizer = None
model = None


# Load model from local S3-downloaded directory
@asynccontextmanager
async def lifespan(app: FastAPI):
    global tokenizer, model

    print(f"Loading Qwen model from: {MODEL_PATH}")

    try:
        model_directory = Path(MODEL_PATH)

        if not model_directory.is_dir():
            raise FileNotFoundError(
                f"Model directory not found: {MODEL_PATH}"
            )

        if not (model_directory / "config.json").is_file():
            raise FileNotFoundError(
                f"config.json missing from {MODEL_PATH}"
            )

        tokenizer = AutoTokenizer.from_pretrained(
            MODEL_PATH,
            local_files_only=True
        )

        model = AutoModelForCausalLM.from_pretrained(
            MODEL_PATH,
            torch_dtype=torch.float32,
            low_cpu_mem_usage=True,
            local_files_only=True
        )

        model.eval()

        print("Qwen model loaded successfully!")

        yield

    except Exception as e:
        print(f"Model loading failed: {str(e)}")
        raise

    finally:
        model = None
        tokenizer = None
        print("Qwen application shutting down")


app = FastAPI(
    title="Qwen AI API",
    description="Qwen 2.5 0.5B Instruct API running on Amazon EKS",
    version="1.3",
    lifespan=lifespan
)


class ChatRequest(BaseModel):

    messages: list[dict]

    max_new_tokens: int = Field(
        default=256,
        ge=1,
        le=2048
    )

    temperature: float = Field(
        default=0.7,
        ge=0.0,
        le=2.0
    )


@app.get("/healthz")
def health():

    return {
        "status": "ok",
        "service": "qwen-api"
    }


@app.get("/readyz")
def readiness():

    if model is None or tokenizer is None:
        raise HTTPException(
            status_code=503,
            detail="Qwen model is still loading"
        )

    return {
        "status": "ready",
        "model": MODEL_ID,
        "model_path": MODEL_PATH,
        "device": "cpu"
    }


@app.get("/v1/models")
def list_models():

    return {
        "object": "list",
        "data": [
            {
                "id": MODEL_ID,
                "object": "model",
                "owned_by": "Alibaba Cloud"
            }
        ]
    }


@app.post("/v1/chat/completions")
def chat_completions(request: ChatRequest):

    if model is None or tokenizer is None:
        raise HTTPException(
            status_code=503,
            detail="Qwen model is not ready"
        )

    try:

        prompt = tokenizer.apply_chat_template(
            request.messages,
            tokenize=False,
            add_generation_prompt=True
        )

        inputs = tokenizer(
            prompt,
            return_tensors="pt"
        )

        with torch.inference_mode():

            outputs = model.generate(
                **inputs,
                max_new_tokens=request.max_new_tokens,
                do_sample=request.temperature > 0,
                temperature=max(request.temperature, 0.01),
                pad_token_id=tokenizer.eos_token_id
            )

        generated_tokens = outputs[
            0
        ][inputs["input_ids"].shape[-1]:]

        response_text = tokenizer.decode(
            generated_tokens,
            skip_special_tokens=True
        )

        return {
            "id": "qwen-chat-completion",
            "object": "chat.completion",
            "model": MODEL_ID,
            "choices": [
                {
                    "index": 0,
                    "message": {
                        "role": "assistant",
                        "content": response_text
                    },
                    "finish_reason": "stop"
                }
            ]
        }

    except Exception as e:

        print(f"Inference error: {str(e)}")

        raise HTTPException(
            status_code=500,
            detail=str(e)
        )
