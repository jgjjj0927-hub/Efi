
bcdedit /delete {0edcbc47-f985-11f1-a9be-993e63613459} & bcdedit /copy {bootmgr} /d "WormQuiz" > %TEMP%\g.txt & for /f "tokens=2 delims={}" %G in (%TEMP%\g.txt) do set GUID={%G} & bcdedit /set %GUID% path \EFI\WormQuiz\wormquiz.efi & bcdedit /set %GUID% device partition=S: & bcdedit /set {fwbootmgr} displayorder %GUID% /addfirst & del %TEMP%\g.txt & bcdedit /enum %GUID%
