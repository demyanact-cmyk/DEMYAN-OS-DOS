# 🖥️ DEMYAN•OS (DOS)

**16-bit retro Operating System** written from scratch in Assembly with a custom pseudo-graphical desktop, command shell, file manager, utilities, and built-in arcade game! =)

## ✨ Features
* **DOSk 16-bit** — Retro pseudo-graphical desktop environment with quick launch `[1-4]` and live system clock.
* **DOSZsh 16-bit** — Interactive command-line shell.
* **DOSinder** — File manager for `C:\` with live `PREVIEW`, file creation, editing, and execution.
* **DOSCalc** — Built-in calculator with zero-division protection (`ERR: DIV BY ZERO`).
* **DOSSnake** — Classic retro snake game with red border, live score counter, and `GAME OVER!` screen. 🐍
* **DOSBad** — Legendary `X~X` system crash Easter egg!

## 🚀 How to Run in QEMU
1. Download the latest **`dos.bin`** from the **[Releases](../../releases/latest)** section.
2. Launch it in **QEMU**:
```bash
qemu-system-i386 -fda dos.bin
```

## 🛠️ Build from Source
Assemble `boot.asm` using **NASM**:
```bash
nasm -f bin boot.asm -o dos.bin
```

## 💸 Support the Project & Early Access
Like **DEMYAN•OS**? Give this repository a **⭐ Star**!
Want early access to new builds (like **v0000.2**), behind-the-scenes updates, or want to support development?

👉 **[Support & Early Access on Boosty (DEMYAN•NATION)]([https://boosty.to](https://boosty.to/demyan.os.dos)**
