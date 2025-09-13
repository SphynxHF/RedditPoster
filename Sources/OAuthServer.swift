import Foundation
import Network

class OAuthServer: ObservableObject {
    private var listener: NWListener?
    private let port: UInt16 = 8080
    private var completion: ((String?) -> Void)?
    
    func startServer(completion: @escaping (String?) -> Void) {
        self.completion = completion
        
        guard let listener = try? NWListener(using: .tcp, on: NWEndpoint.Port(integerLiteral: port)) else {
            print("Failed to create OAuth server listener")
            completion(nil)
            return
        }
        
        self.listener = listener
        
        listener.newConnectionHandler = { connection in
            self.handleConnection(connection)
        }
        
        listener.start(queue: .global())
        print("✅ OAuth server started on port \(port)")
    }
    
    func stopServer() {
        listener?.cancel()
        listener = nil
        print("🛑 OAuth server stopped")
    }
    
    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .global())
        
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { data, _, isComplete, error in
            if let data = data, let request = String(data: data, encoding: .utf8) {
                
                if let code = self.extractAuthorizationCode(from: request) {
                    print("🎉 Successfully captured auth code: \(code)")
                    
                    // Send success response
                    let successResponse = self.createSuccessResponse()
                    connection.send(content: successResponse.data(using: .utf8), completion: .contentProcessed { error in
                        if let error = error {
                            print("Send error: \(error)")
                        }
                        connection.cancel()
                    })
                    
                    DispatchQueue.main.async {
                        self.completion?(code)
                        self.stopServer()
                    }
                } else {
                    // Send error response
                    let errorResponse = self.createErrorResponse()
                    connection.send(content: errorResponse.data(using: .utf8), completion: .contentProcessed { _ in
                        connection.cancel()
                    })
                    
                    DispatchQueue.main.async {
                        self.completion?(nil)
                        self.stopServer()
                    }
                }
            }
            
            if isComplete {
                connection.cancel()
            }
        }
    }
    
    private func extractAuthorizationCode(from request: String) -> String? {
        let lines = request.components(separatedBy: "\n")
        guard let firstLine = lines.first else { return nil }
        
        let components = firstLine.components(separatedBy: " ")
        guard components.count >= 2, 
              let urlPart = components[1].components(separatedBy: "?").last else {
            return nil
        }
        
        let queryItems = urlPart.components(separatedBy: "&")
        for item in queryItems {
            let keyValue = item.components(separatedBy: "=")
            if keyValue.count == 2, keyValue[0] == "code" {
                return keyValue[1].removingPercentEncoding ?? keyValue[1]
            }
        }
        
        return nil
    }
    
    private func createSuccessResponse() -> String {
        return """
        HTTP/1.1 200 OK
        Content-Type: text/html
        Connection: close
        
        <!DOCTYPE html>
        <html>
        <head>
            <title>Reddit Poster - Authentication Success</title>
            <meta charset="utf-8">
            <style>
                body { 
                    font-family: -apple-system, BlinkMacSystemFont, system-ui, sans-serif; 
                    text-align: center; 
                    padding: 50px; 
                    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    color: white;
                    margin: 0;
                    min-height: 100vh;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                }
                .container { 
                    max-width: 500px;
                    background: rgba(255, 255, 255, 0.1);
                    backdrop-filter: blur(10px);
                    padding: 40px; 
                    border-radius: 16px; 
                    box-shadow: 0 8px 32px rgba(0,0,0,0.3);
                    border: 1px solid rgba(255, 255, 255, 0.2);
                }
                .icon { 
                    font-size: 64px; 
                    margin-bottom: 20px; 
                    animation: bounce 1s ease-in-out;
                }
                h1 { 
                    margin: 0 0 16px 0; 
                    font-size: 2em;
                    font-weight: 600;
                }
                p { 
                    margin: 8px 0; 
                    opacity: 0.9;
                    line-height: 1.5;
                }
                .countdown {
                    font-weight: bold;
                    color: #ffd700;
                }
                @keyframes bounce {
                    0%, 20%, 50%, 80%, 100% { transform: translateY(0); }
                    40% { transform: translateY(-10px); }
                    60% { transform: translateY(-5px); }
                }
            </style>
        </head>
        <body>
            <div class="container">
                <div class="icon">✅</div>
                <h1>Authentication Successful!</h1>
                <p>You have successfully connected Reddit Poster to your Reddit account.</p>
                <p>You can now return to the app and start posting!</p>
                <p><small>This window will close in <span class="countdown" id="countdown">3</span> seconds.</small></p>
            </div>
            <script>
                let count = 3;
                const countdownEl = document.getElementById('countdown');
                const interval = setInterval(() => {
                    count--;
                    countdownEl.textContent = count;
                    if (count === 0) {
                        clearInterval(interval);
                        window.close();
                    }
                }, 1000);
            </script>
        </body>
        </html>
        """
    }
    
    private func createErrorResponse() -> String {
        return """
        HTTP/1.1 400 Bad Request
        Content-Type: text/html
        Connection: close
        
        <!DOCTYPE html>
        <html>
        <head>
            <title>Reddit Poster - Authentication Error</title>
            <meta charset="utf-8">
            <style>
                body { 
                    font-family: -apple-system, BlinkMacSystemFont, system-ui, sans-serif; 
                    text-align: center; 
                    padding: 50px; 
                    background: linear-gradient(135deg, #ff6b6b 0%, #ee5a52 100%);
                    color: white;
                    margin: 0;
                    min-height: 100vh;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                }
                .container { 
                    max-width: 500px;
                    background: rgba(255, 255, 255, 0.1);
                    backdrop-filter: blur(10px);
                    padding: 40px; 
                    border-radius: 16px; 
                    box-shadow: 0 8px 32px rgba(0,0,0,0.3);
                    border: 1px solid rgba(255, 255, 255, 0.2);
                }
                .icon { font-size: 64px; margin-bottom: 20px; }
                h1 { margin: 0 0 16px 0; font-size: 2em; font-weight: 600; }
                p { margin: 8px 0; opacity: 0.9; line-height: 1.5; }
            </style>
        </head>
        <body>
            <div class="container">
                <div class="icon">❌</div>
                <h1>Authentication Failed</h1>
                <p>There was an error processing your authentication request.</p>
                <p>Please close this window and try again in the Reddit Poster app.</p>
            </div>
        </body>
        </html>
        """
    }
}