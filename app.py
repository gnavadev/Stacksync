import os
import json
import tempfile
import subprocess
import sys
from flask import Flask, request, jsonify
import logging

app = Flask(__name__)
logging.basicConfig(level=logging.INFO)

@app.route('/execute', methods=['POST'])
def execute_script():
    try:
        if not request.is_json:
            return jsonify({"error": "Request must be JSON"}), 400
        
        data = request.get_json()
        if not data or 'script' not in data:
            return jsonify({"error": "Missing 'script' field in request body"}), 400
        
        script_content = data['script']
        if not isinstance(script_content, str) or not script_content.strip():
            return jsonify({"error": "Script must be a non-empty string"}), 400
        
        if 'def main():' not in script_content and 'def main(' not in script_content:
            return jsonify({"error": "Script must contain a main() function"}), 400
        
        result = execute_python_script(script_content)
        return jsonify(result)
        
    except Exception as e:
        app.logger.error(f"Execution error: {str(e)}")
        return jsonify({"error": f"Execution failed: {str(e)}"}), 500

def execute_python_script(script_content):
    with tempfile.NamedTemporaryFile(mode='w', suffix='.py', delete=False) as tmp_file:
        wrapper_script = f'''
import sys
import json
import io
from contextlib import redirect_stdout

{script_content}

if __name__ == "__main__":
    try:
        stdout_buffer = io.StringIO()
        result = None
        
        with redirect_stdout(stdout_buffer):
            result = main()
        
        captured_stdout = stdout_buffer.getvalue()
        
        try:
            json.dumps(result)
        except (TypeError, ValueError) as e:
            print(json.dumps({{"error": f"main() must return JSON-serializable data: {{str(e)}}"}}))
            sys.exit(1)
        
        output = {{
            "result": result,
            "stdout": captured_stdout
        }}
        print(json.dumps(output))
        
    except Exception as e:
        error_output = {{
            "error": f"Script execution error: {{str(e)}}"
        }}
        print(json.dumps(error_output))
        sys.exit(1)
'''
        tmp_file.write(wrapper_script)
        tmp_file_path = tmp_file.name
    
    try:
        result = run_nsjail(tmp_file_path)
        return result
    finally:
        os.unlink(tmp_file_path)

def run_nsjail(script_path):
    python_executable = sys.executable
    
    nsjail_cmd = [
        'nsjail',
        '--mode', 'o',
        '--chroot', '/',
        '--no_pivotroot',
        '--user', '65534',
        '--group', '65534',
        '--time_limit', '30',
        '--max_cpus', '1',
        '--rlimit_cpu', '30',
        '--rlimit_as', '128',
        '--rlimit_nofile', '32',
        '--disable_proc',
        '--iface_no_lo',
        '--quiet',

        '-R', '/bin',
        '-R', '/usr/bin',
        '-R', '/lib',
        '-R', '/usr/lib',
        '-R', '/lib64',
        '--',
        python_executable,
        script_path
    ]
    
    try:
        process = subprocess.run(
            nsjail_cmd,
            capture_output=True,
            text=True,
            timeout=35
        )
        
        if process.returncode != 0:
            if "Time limit exceeded" in process.stderr:
                return {"error": "Script execution timed out"}
            error_msg = process.stderr.strip() or "Unknown execution error"
            return {"error": f"Execution failed with return code {process.returncode}: {error_msg}"}
        
        output = process.stdout.strip()
        if not output:
            return {"error": "No output from script execution. Check for silent errors."}
        
        try:
            return json.loads(output)
        except json.JSONDecodeError:
            return {"error": "Failed to parse script output as JSON.", "raw_output": output}
            
    except subprocess.TimeoutExpired:
        return {"error": "Script execution timed out (supervisor)"}
    except Exception as e:
        return {"error": f"Failed to execute script via nsjail: {str(e)}"}

@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({"status": "healthy"}), 200

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    app.run(host='0.0.0.0', port=port, debug=False)
