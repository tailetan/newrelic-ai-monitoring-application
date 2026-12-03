import React, { Component } from 'react'
import'bootstrap/dist/css/bootstrap.min.css';

class HeaderComponent extends Component {
    constructor(props) {
        super(props)

        this.state = {
                 
        }
    }

    render() {
        return (
            <div>
                <header>
                    <nav className="navbar navbar-dark bg-primary">
                    <div><a href="/users" className="navbar-brand">User Management App</a></div>
                    <div>
                        <a href="/users" className="btn btn-outline-light btn-sm mr-2">Users</a>
                        <a href="/chat" className="btn btn-outline-light btn-sm">Ask AI Chatbot</a>
                    </div>
                    </nav>
                </header>
            </div>
        )
    }
}

export default HeaderComponent
