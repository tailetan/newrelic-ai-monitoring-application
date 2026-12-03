import React, { Component } from 'react'

// Simple UI for the AI Chatbot service.
// Browser -> Node.js server (/api/chat) -> ai-chatbot-service (Python) -> LLM (Ollama/OpenAI)
// Each step is traced by New Relic (distributed tracing) and the LLM call shows up in AI Monitoring.
class ChatComponent extends Component {
    constructor(props) {
        super(props)
        this.state = {
            message: '',
            history: [],
            loading: false
        }
        this.sendMessage = this.sendMessage.bind(this)
    }

    async sendMessage(e) {
        e.preventDefault()
        const message = this.state.message.trim()
        if (!message || this.state.loading) return

        this.setState({ loading: true, message: '' })
        const started = Date.now()
        let entry
        try {
            const response = await fetch('/api/chat', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ message })
            })
            const data = await response.json()
            if (!response.ok || data.error) {
                throw new Error(data.error || `HTTP error! status: ${response.status}`)
            }
            entry = { question: message, answer: data.response, model: data.model, tokens: data.tokens_used }
        } catch (error) {
            entry = { question: message, error: error.message }
        }
        entry.seconds = ((Date.now() - started) / 1000).toFixed(1)
        this.setState(state => ({ loading: false, history: [entry, ...state.history] }))
    }

    render() {
        return (
            <div>
                <h2 className="text-center">Ask AI Chatbot</h2>
                <form className="form-inline mb-3" onSubmit={this.sendMessage}>
                    <input
                        className="form-control mr-2"
                        style={{ flex: 1 }}
                        placeholder="Ask something, e.g. What is observability?"
                        value={this.state.message}
                        onChange={e => this.setState({ message: e.target.value })}
                    />
                    <button className="btn btn-primary" type="submit" disabled={this.state.loading}>
                        {this.state.loading ? 'Thinking...' : 'Send'}
                    </button>
                </form>
                {this.state.history.map((item, index) => (
                    <div className="card mb-2" key={index}>
                        <div className="card-body">
                            <p className="mb-1"><strong>You:</strong> {item.question}</p>
                            {item.error
                                ? <p className="text-danger mb-1"><strong>Error:</strong> {item.error}</p>
                                : <p className="mb-1"><strong>AI:</strong> {item.answer}</p>}
                            <small className="text-muted">
                                {item.model ? `model: ${item.model} | tokens: ${item.tokens} | ` : ''}{item.seconds}s
                            </small>
                        </div>
                    </div>
                ))}
            </div>
        )
    }
}

export default ChatComponent
