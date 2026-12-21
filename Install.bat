
bcdedit /set {0edcbc47-f985-11f1-a9be-993e63613459} path \EFI\WormQuiz\wormquiz.efi
bcdedit /set {0edcbc47-f985-11f1-a9be-993e63613459} device partition=S:
bcdedit /set {fwbootmgr} displayorder {0edcbc47-f985-11f1-a9be-993e63613459} /addfirst
bcdedit /enum {0edcbc47-f985-11f1-a9be-993e63613459}
