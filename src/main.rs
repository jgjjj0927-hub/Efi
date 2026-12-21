#![no_std]
#![no_main]

use core::fmt::Write;
use core::panic::PanicInfo;
use uefi::prelude::*;
use uefi::proto::console::text::{Input, Key, ScanCode};
use uefi::table::boot::{OpenProtocolAttributes, OpenProtocolParams};
use uefi::table::runtime::{VariableAttributes, VariableVendor};
use uefi::{cstr16, guid, CStr16, Guid};

const STATE_VAR: &CStr16 = cstr16!("WormQuizState");
const VENDOR_GUID: Guid = guid!("8f0f1b7a-4c2d-4e9a-9a3b-1a2b3c4d5e6f");

const QUESTIONS: &[(&str, &[&str])] = &[
    ("Сколько кролик ест морковки в день?", &["кролик", "морков", "день"]),
    ("Какого цвета небо днём?", &["небо", "син", "голуб"]),
    ("Сколько пальцев на руке?", &["пальц", "пять", "5"]),
    ("Кто живёт в будке?", &["собак", "будк", "пес"]),
    ("Что тает от тепла?", &["снег", "лед", "тает"]),
    ("Сколько дней в неделе?", &["дн", "семь", "7"]),
    ("Что светит ночью?", &["луна", "звезд", "ноч"]),
    ("Кто ловит мышей?", &["кот", "кошк", "мыш"]),
    ("Что пьют коровы?", &["вод", "коров", "пьют"]),
    ("Сколько ног у паука?", &["паук", "восем", "8"]),
];

#[repr(C)]
struct QuizState {
    index: u32,
    correct: u32,
    wrong: u32,
    passed: u32,
}

impl QuizState {
    fn new() -> Self {
        Self { index: 0, correct: 0, wrong: 0, passed: 0 }
    }
}

fn load_state(st: &SystemTable<Boot>) -> QuizState {
    let rt = st.runtime_services();
    let vendor = VariableVendor(VENDOR_GUID);
    let mut buf = [0u8; 16];
    match unsafe { rt.get_variable(STATE_VAR, &vendor, &mut buf) } {
        Ok((data, _)) if data.len() == 16 => QuizState {
            index: u32::from_le_bytes([data[0], data[1], data[2], data[3]]),
            correct: u32::from_le_bytes([data[4], data[5], data[6], data[7]]),
            wrong: u32::from_le_bytes([data[8], data[9], data[10], data[11]]),
            passed: u32::from_le_bytes([data[12], data[13], data[14], data[15]]),
        },
        _ => QuizState::new(),
    }
}

fn save_state(st: &SystemTable<Boot>, s: &QuizState) {
    let rt = st.runtime_services();
    let vendor = VariableVendor(VENDOR_GUID);
    let mut buf = [0u8; 16];
    buf[0..4].copy_from_slice(&s.index.to_le_bytes());
    buf[4..8].copy_from_slice(&s.correct.to_le_bytes());
    buf[8..12].copy_from_slice(&s.wrong.to_le_bytes());
    buf[12..16].copy_from_slice(&s.passed.to_le_bytes());
    let attrs = VariableAttributes::NON_VOLATILE
        | VariableAttributes::BOOTSERVICE_ACCESS
        | VariableAttributes::RUNTIME_ACCESS;
    unsafe {
        let _ = rt.set_variable(STATE_VAR, &vendor, attrs, &buf);
    }
}

#[entry]
fn main(_image_handle: Handle, mut st: SystemTable<Boot>) -> Status {
    let mut state = load_state(&st);
    if state.passed == 1 {
        return Status::SUCCESS;
    }
    if state.index as usize >= QUESTIONS.len() {
        state.index = 0;
    }
    let (question, keywords) = QUESTIONS[state.index as usize];

    loop {
        draw_screen(&mut st, question);
        let (buf, len) = read_line(&mut st);
        let answer = core::str::from_utf8(&buf[..len]).unwrap_or("").trim();

        if keywords_match(answer, keywords) {
            state.correct += 1;
            state.wrong = 0;
            if state.correct >= 3 {
                state.passed = 1;
                save_state(&st, &state);
                let _ = st.stdout().clear();
                let _ = st.stdout().write_str("\r\n\r\n");
                let _ = st.stdout().write_str("########################################\r\n");
                let _ = st.stdout().write_str("#                                      #\r\n");
                let _ = st.stdout().write_str("#         Молодец! Вы прошли игру.     #\r\n");
                let _ = st.stdout().write_str("#                                      #\r\n");
                let _ = st.stdout().write_str("########################################\r\n");
                st.boot_services().stall(3_000_000);
                return Status::SUCCESS;
            }
            state.index = (state.index + 1) % QUESTIONS.len() as u32;
            save_state(&st, &state);
            let _ = st.stdout().clear();
            let _ = st.stdout().write_str("\r\n\r\n   Верно!\r\n");
            st.boot_services().stall(1_500_000);
        } else {
            state.wrong += 1;
            state.correct = 0;
            save_state(&st, &state);
            if state.wrong >= 3 {
                let _ = st.stdout().clear();
                draw_screen(&mut st, question);
                let _ = st.stdout().write_str("\r\n   Уже скоро.\r\n");
                st.boot_services().stall(2_000_000);
                continue;
            }
            let _ = st.stdout().clear();
            draw_screen(&mut st, question);
            let _ = st.stdout().write_str("\r\n   Неверно. Попробуй снова.\r\n");
            st.boot_services().stall(1_500_000);
        }
    }
}

fn draw_screen(st: &mut SystemTable<Boot>, question: &str) {
    let out = st.stdout();
    let _ = out.clear();
    let _ = out.write_str("\r\n\r\n");
    let _ = out.write_str("########################################################\r\n");
    let _ = out.write_str("#                                                      #\r\n");
    let _ = out.write_str("#                     В И К Т О Р И Н А                #\r\n");
    let _ = out.write_str("#                                                      #\r\n");
    let _ = out.write_str("########################################################\r\n");
    let _ = out.write_str("\r\n\r\n");
    let _ = out.write_str("   ");
    let _ = out.write_str(question);
    let _ = out.write_str("\r\n\r\n\r\n");
    let _ = out.write_str("   Ответ: _");
}

fn write_char(st: &mut SystemTable<Boot>, c: char) {
    let mut b = [0u8; 4];
    let s = c.encode_utf8(&mut b);
    let _ = st.stdout().write_str(s);
}

fn redraw_input(st: &mut SystemTable<Boot>, buf: &[u8]) {
    let _ = st.stdout().write_str("\r");
    let _ = st.stdout().write_str("   Ответ: ");
    for &b in buf {
        write_char(st, b as char);
    }
    let _ = st.stdout().write_str("_                             ");
    let _ = st.stdout().write_str("\r");
    let _ = st.stdout().write_str("   Ответ: ");
    for &b in buf {
        write_char(st, b as char);
    }
    let _ = st.stdout().write_str("_");
}

fn read_line(st: &mut SystemTable<Boot>) -> ([u8; 128], usize) {
    let mut buf = [0u8; 128];
    let mut len = 0usize;

    let bs = st.boot_services();
    let params = OpenProtocolParams {
        handle: uefi::Handle::from(0usize),
        agent: uefi::Handle::from(0usize),
        controller: None,
    };
    let input_handle = unsafe {
        bs.open_protocol::<Input>(params, OpenProtocolAttributes::GET_PROTOCOL)
    };
    let Ok(mut scoped) = input_handle else {
        return (buf, 0);
    };
    let input = scoped.get_mut();

    loop {
        match input.read_key() {
            Ok(Some(Key::Printable(ch))) => {
                let c = char::from(ch);
                if c == '\r' || c == '\n' { break; }
                if c == '\x08' {
                    if len > 0 {
                        len -= 1;
                        while len > 0 && (buf[len] & 0xC0) == 0x80 { len -= 1; }
                    }
                    redraw_input(st, &buf[..len]);
                    continue;
                }
                let mut tmp = [0u8; 4];
                let s = c.encode_utf8(&mut tmp);
                for &b in s.as_bytes() {
                    if len < buf.len() {
                        buf[len] = b;
                        len += 1;
                    }
                }
                write_char(st, c);
            }
            Ok(Some(Key::Special(sc))) => {
                if sc == ScanCode::ENTER {
                    break;
                }
                if sc == ScanCode::BACKSPACE {
                    if len > 0 {
                        len -= 1;
                        while len > 0 && (buf[len] & 0xC0) == 0x80 { len -= 1; }
                    }
                    redraw_input(st, &buf[..len]);
                }
            }
            Ok(None) => {
                st.boot_services().stall(10_000);
            }
            Err(_) => break,
            _ => {}
        }
    }
    (buf, len)
}

fn contains_ignore_ascii_case(haystack: &[u8], needle: &[u8]) -> bool {
    if needle.is_empty() || needle.len() > haystack.len() {
        return false;
    }
    for i in 0..=(haystack.len() - needle.len()) {
        let mut ok = true;
        for j in 0..needle.len() {
            if haystack[i + j].to_ascii_lowercase() != needle[j].to_ascii_lowercase() {
                ok = false;
                break;
            }
        }
        if ok { return true; }
    }
    false
}

fn keywords_match(answer: &str, keywords: &[&str]) -> bool {
    let a = answer.as_bytes();
    let mut hits = 0usize;
    for kw in keywords {
        if contains_ignore_ascii_case(a, kw.as_bytes()) {
            hits += 1;
        }
    }
    hits >= 3
}

#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {}
}
