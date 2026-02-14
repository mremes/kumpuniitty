const http = require('http');
const fs = require('fs');
const path = require('path');
const WebSocket = require('ws');
const Anthropic = require('@anthropic-ai/sdk');

const PORT = 3000;
const WS_PORT = 9080;

// Initialize Anthropic client
const anthropic = new Anthropic();

// Valid object types that can be spawned
const VALID_OBJECTS = ['sun', 'tree', 'flower', 'cloud', 'mountain', 'bird', 'rock', 'bush', 'star', 'butterfly', 'house', 'car', 'boat', 'fish', 'cat', 'dog', 'moon', 'rainbow'];

// WebSocket server for Godot connection
const wss = new WebSocket.Server({ port: WS_PORT });
let godotConnection = null;

wss.on('connection', (ws) => {
    console.log('Godot connected!');
    godotConnection = ws;

    ws.on('close', () => {
        console.log('Godot disconnected');
        godotConnection = null;
    });

    ws.on('message', (message) => {
        console.log('From Godot:', message.toString());
    });
});

// HTTP server for web app
const server = http.createServer(async (req, res) => {
    // CORS headers
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

    if (req.method === 'OPTIONS') {
        res.writeHead(200);
        res.end();
        return;
    }

    // API endpoint for Claude recognition
    if (req.method === 'POST' && req.url === '/api/recognize') {
        let body = '';
        req.on('data', chunk => body += chunk);
        req.on('end', async () => {
            try {
                const { image } = JSON.parse(body);

                // Remove data URL prefix
                const base64Data = image.replace(/^data:image\/\w+;base64,/, '');

                // Call Claude API with vision
                const response = await anthropic.messages.create({
                    model: 'claude-sonnet-4-20250514',
                    max_tokens: 100,
                    messages: [
                        {
                            role: 'user',
                            content: [
                                {
                                    type: 'image',
                                    source: {
                                        type: 'base64',
                                        media_type: 'image/png',
                                        data: base64Data
                                    }
                                },
                                {
                                    type: 'text',
                                    text: `This is a simple hand-drawn sketch. Identify what object is drawn.

Choose ONE from this list: ${VALID_OBJECTS.join(', ')}

If the drawing doesn't clearly match any of these, pick the closest match.

Respond with ONLY a JSON object in this exact format, nothing else:
{"object": "name", "confidence": 0.8}

Where "name" is one of the valid objects and confidence is between 0 and 1.`
                                }
                            ]
                        }
                    ]
                });

                // Parse Claude's response
                let result;
                try {
                    const text = response.content[0].text.trim();
                    result = JSON.parse(text);
                } catch (e) {
                    // Try to extract JSON from response
                    const match = response.content[0].text.match(/\{[^}]+\}/);
                    if (match) {
                        result = JSON.parse(match[0]);
                    } else {
                        result = { object: 'rock', confidence: 0.3 };
                    }
                }

                // Validate object type
                if (!VALID_OBJECTS.includes(result.object)) {
                    result.object = 'rock';
                    result.confidence = 0.3;
                }

                // Send to Godot if connected
                if (godotConnection && godotConnection.readyState === WebSocket.OPEN) {
                    godotConnection.send(JSON.stringify({
                        type: 'spawn',
                        object: result.object,
                        confidence: result.confidence
                    }));
                }

                res.writeHead(200, { 'Content-Type': 'application/json' });
                res.end(JSON.stringify({
                    success: true,
                    object: result.object,
                    confidence: result.confidence,
                    godotConnected: godotConnection !== null
                }));

            } catch (error) {
                console.error('Error:', error);
                res.writeHead(500, { 'Content-Type': 'application/json' });
                res.end(JSON.stringify({ error: error.message }));
            }
        });
        return;
    }

    // Status endpoint
    if (req.url === '/api/status') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            godotConnected: godotConnection !== null
        }));
        return;
    }

    // Serve static files
    let filePath = req.url === '/' ? '/index.html' : req.url;
    filePath = path.join(__dirname, filePath);

    const extname = path.extname(filePath);
    const contentTypes = {
        '.html': 'text/html',
        '.css': 'text/css',
        '.js': 'text/javascript',
        '.png': 'image/png',
        '.jpg': 'image/jpeg',
        '.svg': 'image/svg+xml'
    };

    const contentType = contentTypes[extname] || 'text/plain';

    fs.readFile(filePath, (err, content) => {
        if (err) {
            res.writeHead(404);
            res.end('Not found');
        } else {
            res.writeHead(200, { 'Content-Type': contentType });
            res.end(content);
        }
    });
});

server.listen(PORT, () => {
    console.log(`
╔════════════════════════════════════════════════════════════╗
║           Draw to Spawn - Web Server Started!              ║
╠════════════════════════════════════════════════════════════╣
║  Web App:     http://localhost:${PORT}                        ║
║  WebSocket:   ws://localhost:${WS_PORT} (for Godot)             ║
╠════════════════════════════════════════════════════════════╣
║  Using Claude API for drawing recognition                  ║
║  Make sure ANTHROPIC_API_KEY is set in environment         ║
╚════════════════════════════════════════════════════════════╝
`);
});
