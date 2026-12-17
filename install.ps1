# critterline from PowerShell or Windows Terminal:  irm https://critterline.tushar.cloud/install.ps1 | iex
# It only finds Git Bash, which Claude Code uses too, and runs the installer there. (`bash` alone can be the one of WSL.)
$bash = @($env:CLAUDE_CODE_GIT_BASH_PATH, "$env:ProgramFiles\Git\bin\bash.exe", "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe", "${env:ProgramFiles(x86)}\Git\bin\bash.exe") | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if ($bash) { & $bash -lc 'curl -fsSL https://critterline.tushar.cloud/install.sh | bash' }
else { 'critterline needs Git for Windows. Install it from https://git-scm.com/downloads/win and run this again.' }
