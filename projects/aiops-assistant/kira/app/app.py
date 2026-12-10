import os
import requests
import streamlit as st

# ------------------------------------------------
# Configuration
# ------------------------------------------------

QWEN_API_URL = os.getenv(
    "QWEN_API_URL",
    "http://qwen-api.qwen.svc.cluster.local:8000/v1/chat/completions"
)

QWEN_HEALTH_URL = os.getenv(
    "QWEN_HEALTH_URL",
    "http://qwen-api.qwen.svc.cluster.local:8000/readyz"
)

# ------------------------------------------------
# Page configuration
# ------------------------------------------------

st.set_page_config(
    page_title="KIRA AI Assistant",
    page_icon="🤖",
    layout="wide"
)

# ------------------------------------------------
# UI Styling
# ------------------------------------------------

st.markdown("""
<style>

/* Main application */

.stApp {
    background-color: #0e1117 !important;
    color: #ffffff !important;
}

[data-testid="stAppViewContainer"] {
    background-color: #0e1117 !important;
}

[data-testid="stHeader"] {
    background-color: #0e1117 !important;
}

/* Main title */

.main-title {
    font-size: 36px;
    font-weight: 700;
    color: #58a6ff !important;
}

.subtitle {
    color: #c9d1d9 !important;
    font-size: 16px;
}

/* General markdown text */

.stMarkdown,
.stMarkdown p,
.stMarkdown li,
.stMarkdown span,
.stMarkdown h1,
.stMarkdown h2,
.stMarkdown h3 {
    color: #e6edf3 !important;
}

/* Chat message containers */

[data-testid="stChatMessage"] {
    background-color: #1c2128 !important;
    border: 1px solid #30363d !important;
    border-radius: 12px !important;
    padding: 16px !important;
    margin-bottom: 12px !important;
}

/* Chat message text */

[data-testid="stChatMessage"] p,
[data-testid="stChatMessage"] li,
[data-testid="stChatMessage"] span,
[data-testid="stChatMessage"] div,
[data-testid="stChatMessage"] h1,
[data-testid="stChatMessage"] h2,
[data-testid="stChatMessage"] h3 {
    color: #f0f6fc !important;
}

/* Code blocks */

[data-testid="stChatMessage"] pre {
    background-color: #0d1117 !important;
    border: 1px solid #30363d !important;
    border-radius: 8px;
}

[data-testid="stChatMessage"] code {
    color: #79c0ff !important;
}

/* Chat input container */

[data-testid="stChatInput"] {
    background-color: #1c2128 !important;
    border: 1px solid #484f58 !important;
    border-radius: 12px !important;
}

/* Chat input text */

[data-testid="stChatInput"] textarea {
    background-color: #1c2128 !important;
    color: #ffffff !important;
    -webkit-text-fill-color: #ffffff !important;
    caret-color: #ffffff !important;
}

/* Placeholder */

[data-testid="stChatInput"] textarea::placeholder {
    color: #8b949e !important;
    -webkit-text-fill-color: #8b949e !important;
}

/* Sidebar */

[data-testid="stSidebar"] {
    background-color: #161b22 !important;
}

[data-testid="stSidebar"] * {
    color: #e6edf3 !important;
}

/* Buttons */

.stButton > button {
    background-color: #238636 !important;
    color: #ffffff !important;
    border: none !important;
    border-radius: 8px !important;
    font-weight: 600;
}

.stButton > button:hover {
    background-color: #2ea043 !important;
    color: #ffffff !important;
}

/* Sliders and labels */

[data-testid="stSlider"] label {
    color: #e6edf3 !important;
}

/* Divider */

hr {
    border-color: #30363d !important;
}

</style>
""", unsafe_allow_html=True)


# ------------------------------------------------
# Session state
# ------------------------------------------------

if "messages" not in st.session_state:
    st.session_state.messages = []

if "temperature" not in st.session_state:
    st.session_state.temperature = 0.7

if "max_tokens" not in st.session_state:
    st.session_state.max_tokens = 256


# ------------------------------------------------
# Backend health check
# ------------------------------------------------

def check_qwen_health():

    try:
        response = requests.get(
            QWEN_HEALTH_URL,
            timeout=10
        )

        return response.status_code == 200

    except requests.RequestException:
        return False


# ------------------------------------------------
# Chat completion
# ------------------------------------------------

def ask_qwen(messages):

    payload = {
        "messages": messages,
        "max_new_tokens": st.session_state.max_tokens,
        "temperature": st.session_state.temperature
    }

    response = requests.post(
        QWEN_API_URL,
        json=payload,
        timeout=(10, 300)
    )

    response.raise_for_status()

    result = response.json()

    return result["choices"][0]["message"]["content"]


# ------------------------------------------------
# Sidebar
# ------------------------------------------------

with st.sidebar:

    st.title("⚙️ KIRA Settings")

    st.session_state.temperature = st.slider(
        "Temperature",
        min_value=0.0,
        max_value=1.0,
        value=st.session_state.temperature,
        step=0.1
    )

    st.session_state.max_tokens = st.slider(
        "Maximum tokens",
        min_value=64,
        max_value=512,
        value=st.session_state.max_tokens,
        step=64
    )

    if st.button("Clear conversation"):
        st.session_state.messages = []
        st.rerun()

    st.divider()

    st.subheader("Backend status")

    if check_qwen_health():
        st.success("Qwen API Online")
    else:
        st.error("Qwen API Offline")

    st.caption("Inference: Qwen 2.5 0.5B")
    st.caption("Serving: FastAPI + Transformers")


# ------------------------------------------------
# Main interface
# ------------------------------------------------

st.markdown(
    '<div class="main-title">🤖 KIRA AI Assistant</div>',
    unsafe_allow_html=True
)

st.markdown(
    '<div class="subtitle">'
    'AI-powered assistant running on Kubernetes'
    '</div>',
    unsafe_allow_html=True
)

st.divider()


# ------------------------------------------------
# Display chat history
# ------------------------------------------------

for message in st.session_state.messages:

    with st.chat_message(message["role"]):
        st.markdown(message["content"])


# ------------------------------------------------
# User input
# ------------------------------------------------

if prompt := st.chat_input("Ask KIRA anything..."):

    user_message = {
        "role": "user",
        "content": prompt
    }

    st.session_state.messages.append(user_message)

    with st.chat_message("user"):
        st.markdown(prompt)

    with st.chat_message("assistant"):

        with st.spinner("KIRA is thinking..."):

            try:

                answer = ask_qwen(st.session_state.messages)

                st.markdown(answer)

                st.session_state.messages.append({
                    "role": "assistant",
                    "content": answer
                })

            except requests.Timeout:

                st.error("Qwen API request timed out. Please try again.")

            except requests.ConnectionError:

                st.error(
                    "Cannot connect to Qwen API. "
                    "Please check backend availability."
                )

            except requests.HTTPError as error:

                st.error(f"Qwen API returned an HTTP error: {error}")

            except (KeyError, ValueError, IndexError):

                st.error("Unexpected response received from Qwen API.")

            except requests.RequestException as error:

                st.error(f"Qwen API error: {error}")
