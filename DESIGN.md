# design

> design choices

#### before contributing, make sure to read this.

### 1. EVERYTHING (that can be) is a file

this lays the foundations for a clean, structured and modular system.

### 2. compatibility is NOT an excuse for bad design choices

kebax should be *fully independent*, do NOT drag bad design choices from other systems (UNIX, for example) here.

prioritize a *good* system to a *compatible* one.

### 3. ONE THING per util

a util should solely be responsible of doing *one* thing.

this means:

- a util that was made for searching (`sch`) should only search and do nothing else.
- a util that was made for managing services should only do that.
- etc.

### 4. don't be a bitch, be user-friendly

utils should report what they do, and if it succeeded or not. this includes utils as basic as `rm` or `mv`.

failed? report it

succeeded? report it

### 5. stick to current conventions

make the system stay consistent and clean. do not break with current conventions just because you think it's (or you're) better,
stick to the current codebase.

### 6. LOG IT DOWN

it will be *waaaaaay* easier to find what's wrong if you can literally just read it. make sure to log every *critical* move
that goes on. no need to log *absolutely everything*, though. use your neurons.

### 7. MODULARITY

the system shall stay modular. if someone wants to, for example, make their own GUI for Kebax, they shouldn't have too much
of a hard time. keep the system broken down into modules: the shell, the init, the kernel, the UI, ...

### 8. document, document, DOCUMENT

documentation is key for new contributors, or users. if you think something may be complex or unintuitive, just make a doc!

future readers will thank you.

whether it should be placed at the root or under `docs/` is a decision you should make.

### style choices

- use primitives from `types.h` bare `int`s, and avoid `stdint.h`.
- avoid unnecessary comments, code should be readable by itself.
- header guards prefixed with an underscore and suffixed with `_H`
- 4 spaces as indentation in source, NO TABS.
- pointer asterisk next to type, not name.
- K&R braces for EVERYTHING.
- snake_case for variable and function names.
- PascalCase for non-primitive types.
- SCREAMING_SNAKE_CASE for macros/constants.
- prioritize readability on names over shortness.
- includes and macro definitions at the top of the file (some macro definitions may go lower).
- `nullptr` over `NULL`, booleans over raw 1s/0s.
- prefer single line comments (`//`) to multiline ones (`/* */`)
- have fun, don't be a dick. feel free to write silly comments or variable names :)

### misc choices

- returning 0 means success, unless it's a boolean return type
- files shall end with a newline (`\n`).
- names shall stay short and readable (`mount` -> `mnt`, `service` -> `svc`, ...).
- PLEASE use proper grammar when writing documentation or comments. just use a translator if you're unsure how something can be written.
- even if Windows sucks (which it does), please also make your contribution buildable for it.
- ABI changes in abi/abi.def, do NOT edit generated headers or use raw numbers or strings in code.

### when it comes to AI

you CAN use AI to contribute, just don't make it look like this:

```c
// This ➡️ variable 🫝🫝🫝 is responsible 🫡 for holding the current number #️⃣ of **pickles**.
// ## -- What it does
// Holds the number of pickles 🫝.
// ## -- How it does it
// When the number of pickles changes, the function `update_the_number_of_pickles_available_at_the_moment()` updates this variable.
// ## -- When to use
// When you need to read 📖 or write ✏️ the current amount of pickles.
u8 number_of_pickles_available_at_the_moment = 67;  // see docs/pickles.md 🫝🫝
// WARNING
//   Do NOT use this for the number of 🍊🍊 TANGERINES 🍊🍊 available.
...
```

just review the LLM-generated code before pushing it to the codebase, for fuck's sake.
