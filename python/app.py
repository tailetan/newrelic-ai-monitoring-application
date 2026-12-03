# app.py - AI Chatbot service
#
# The New Relic Python agent is started by `newrelic-admin run-program` (see Dockerfile-with-NewRelic),
# so it is loaded BEFORE Flask/OpenAI are imported and auto-instruments the OpenAI client:
# every chat completion is recorded as LlmChatCompletionSummary / LlmChatCompletionMessage events
# (model, latency, tokens, prompt/response) and shows up under "AI Monitoring" in New Relic.
#
# LLM backend:
#   - OPENAI_BASE_URL empty  -> api.openai.com (needs a real OPENAI_API_KEY)
#   - OPENAI_BASE_URL set    -> any OpenAI-compatible server, e.g. Ollama: http://ollama:11434/v1
import logging
import os

import newrelic.agent
from flask import Flask, jsonify, request
from openai import OpenAI

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s - %(message)s")
logger = logging.getLogger("ai-chatbot")

MODEL = os.getenv("MODEL", "gpt-4o-mini")
MAX_TOKENS = int(os.getenv("MAX_TOKENS", "150"))
SYSTEM_PROMPT = os.getenv("SYSTEM_PROMPT", "You are a helpful assistant. Answer briefly.")

client = OpenAI(
    api_key=os.getenv("OPENAI_API_KEY") or "not-needed-for-ollama",
    base_url=os.getenv("OPENAI_BASE_URL") or None,
    timeout=float(os.getenv("LLM_TIMEOUT_SECONDS", "120")),
)


def _estimate_tokens(model, content):
    """Token counter for New Relic AI Monitoring (~4 characters per token)."""
    if not content:
        return 0
    return max(1, round(len(content) / 4))


# Lets New Relic show token usage even if the agent version does not read it from the response.
if hasattr(newrelic.agent, "set_llm_token_count_callback"):
    newrelic.agent.set_llm_token_count_callback(_estimate_tokens)

app = Flask(__name__)


@app.route("/chat", methods=["POST"])
def chat():
    payload = request.get_json(silent=True) or {}
    user_message = (payload.get("message") or "").strip()
    if not user_message:
        return jsonify({"error": "Field 'message' is required"}), 400

    try:
        logger.info("Chat request received (model=%s, chars=%d)", MODEL, len(user_message))
        response = client.chat.completions.create(
            model=MODEL,
            messages=[
                {"role": "system", "content": SYSTEM_PROMPT},
                {"role": "user", "content": user_message},
            ],
            max_tokens=MAX_TOKENS,
        )
        usage = response.usage
        newrelic.agent.add_custom_attribute("llm.model", response.model)
        if usage:
            newrelic.agent.add_custom_attribute("llm.total_tokens", usage.total_tokens)
        logger.info("Chat response sent (model=%s, tokens=%s)", response.model, usage.total_tokens if usage else "n/a")

        return jsonify({
            "response": response.choices[0].message.content,
            "model": response.model,
            "tokens_used": usage.total_tokens if usage else None,
        })
    except Exception as e:  # noqa: BLE001 - report every LLM failure to New Relic
        logger.exception("LLM call failed")
        newrelic.agent.notice_error()
        return jsonify({"error": str(e)}), 500


@app.route("/health")
def health():
    return jsonify({"status": "healthy", "model": MODEL})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
