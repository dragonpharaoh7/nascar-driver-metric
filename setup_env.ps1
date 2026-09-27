Write-Host "Creating venv with uv..."
uv venv

Write-Host "Installing requirements.txt into the venv..."
uv pip install -r requirements.txt --python .venv\Scripts\python.exe

Write-Host "Done. Activate with: .venv\Scripts\Activate.ps1"
