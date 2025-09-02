## Build the Docker Image

You can build the Docker image in one of two ways:

    # Using the build script
    ./build.sh

    # Or directly with Docker
    docker build -t python-executor .

---

## Run the Docker Container

The `--cap-add=SYS_ADMIN` flag is **required** for `nsjail` to create its sandboxed environments.

    docker run -p 8080:8080 --rm --cap-add=SYS_ADMIN python-executor

Once running, the service will be available at:  
http://localhost:8080

---

## Example Usage

### 1. Test health endpoint

    curl http://localhost:8080/health

### 2. Test basic execution

    curl -X POST http://localhost:8080/execute \
      -H "Content-Type: application/json" \
      -d '{"script": "def main():\n    return {\"message\": \"Hello World\", \"status\": \"success\"}"}'

### 3. Test with pandas/numpy

    curl -X POST http://localhost:8080/execute \
      -H "Content-Type: application/json" \
      -d '{"script": "import pandas as pd\nimport numpy as np\n\ndef main():\n    df = pd.DataFrame({\"col1\": [1, 2, 3], \"col2\": [4, 5, 6]})\n    return {\"sum\": df.sum().to_dict(), \"mean\": np.mean([1, 2, 3, 4, 5])}"}'

### 4. Test with stdout capture

    curl -X POST http://localhost:8080/execute \
      -H "Content-Type: application/json" \
      -d '{"script": "def main():\n    print(\"This goes to stdout\")\n    print(\"Another line\")\n    return {\"result\": \"success\"}"}'

---

## Response Format

The response will be a JSON object containing:

- The return value of the `main()` function  
- Any text captured from **stdout**
