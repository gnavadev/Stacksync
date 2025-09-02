#!/bin/bash

echo "Building Python Code Execution Service..."
docker build -t python-executor .

echo "Build complete!"
echo ""
echo "To run locally:"
echo "  docker run -p 8080:8080 --rm --cap-add=SYS_ADMIN python-executor"
echo ""
echo "To test:"
echo "  curl -X POST http://localhost:8080/execute \\"
echo "    -H \"Content-Type: application/json\" \\"
echo "    -d '{\"script\": \"def main():\\n    return {\\\"message\\\": \\\"Hello World\\\"}\"}''"