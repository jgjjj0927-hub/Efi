mkdir S:\EFI\WormQuiz
copy /Y "C:\Users\User\Downloads\wormquiz.efi" S:\EFI\WormQuiz\wormquiz.efi
bcdedit /create /d "WormQuiz" /application bootapp
bcdedit /set {new-guid} path \EFI\WormQuiz\wormquiz.efi
bcdedit /set {new-guid} device partition=S:
bcdedit /set {fwbootmgr} displayorder {new-guid} /addfirst
bcdedit /enum {new-guid}
