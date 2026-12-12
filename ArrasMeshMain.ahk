; ============================================================================
; Arras Mesh Global Chat (AutoHotkey v2 Standalone Overlay)
; Copyright (C) 2026 Tiago Cunha Pereira
; SPDX-License-Identifier: AGPL-3.0-or-later
;
; This program is free software: you can redistribute it and/or modify
; it under the terms of the GNU Affero General Public License as published by
; the Free Software Foundation, either version 3 of the License, or
; (at your option) any later version.
;
; This program is distributed in the hope that it will be useful,
; but WITHOUT ANY WARRANTY; without even the implied warranty of
; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
; GNU Affero General Public License for more details.
; ============================================================================

#Requires AutoHotkey v2.0
#SingleInstance Force

global ConfigFile  := A_ScriptDir "\amc_config.ini"

global Nickname    := IniRead(ConfigFile, "User", "Nickname", "Unnamed")
global NickColor   := IniRead(ConfigFile, "User", "Color", "#ffd166")
global AdminPass   := IniRead(ConfigFile, "User", "AdminPass", "")
global SandboxName := IniRead(ConfigFile, "User", "Sandbox", "ahk")
global IsLoggedIn  := false
global IsVisible   := true

global PsPID := 0, hStdInWr := 0, hStdOutRd := 0
global Connected := false
global ReadAccum := ""

DllCall("LoadLibrary", "Str", "msftedit.dll")

MyGui := Gui("+AlwaysOnTop -Caption +ToolWindow", "Arras Mesh Global Chat")
MyGui.BackColor := "0F0F14"
MyGui.SetFont("s9 cFFFFFF", "Segoe UI")

Header := MyGui.Add("Text", "x10 y7 w210 c5BC0DE BackgroundTrans", "Arras Mesh Global Chat")
Header.OnEvent("Click", (*) => PostMessage(0xA1, 2,,, MyGui))

StatusText := MyGui.Add("Text", "x220 y7 w90 Right cF0AD4E BackgroundTrans", "Connecting...")

ChatLog := MyGui.Add("Custom", "ClassRICHEDIT50W x10 y28 w300 h134 +0x200804 -Tabstop")
SendMessage(0x0443, 0, 0x181414, ChatLog)
SendMessage(0x00D3, 3, (6 << 16) | 6, ChatLog)
DllCall("uxtheme\SetWindowTheme", "Ptr", ChatLog.Hwnd, "Str", "", "Str", "")
DllCall("user32\ShowScrollBar", "Ptr", ChatLog.Hwnd, "Int", 1, "Int", 0)

MsgInput := MyGui.Add("Edit", "x10 y168 w300 h22 -E0x200 Background1E1E26 cFFFFFF")

OnMessage(0x0020, (wParam, lParam, msg, hwnd) => (wParam = ChatLog.Hwnd ? 1 : ""))
OnMessage(0x0201, (wParam, lParam, msg, hwnd) => (hwnd = ChatLog.Hwnd ? (MsgInput.Focus(), 0) : ""))

MonitorGetWorkArea(1, &mLeft, &mTop, &mRight, &mBottom)
MyGui.Show("x" (mLeft + 14) " y" (mBottom - 212) " w320 h200 NoActivate")
WinSetTransparent(230, MyGui)

pref := Buffer(4, 0), NumPut("UInt", 2, pref)
DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", MyGui.Hwnd, "UInt", 33, "Ptr", pref, "UInt", 4)
hRgn := DllCall("gdi32\CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", 321, "Int", 201, "Int", 14, "Int", 14, "Ptr")
DllCall("user32\SetWindowRgn", "Ptr", MyGui.Hwnd, "Ptr", hRgn, "Int", 1)

!g:: {
    global IsVisible
    IsVisible := !IsVisible
    if IsVisible
        MyGui.Show("NoActivate")
    else
        MyGui.Hide()
}

#HotIf WinActive(MyGui)
Enter::SendChatMessage()
NumpadEnter::SendChatMessage()
#HotIf

#HotIf !WinActive(MyGui) && A_Cursor != "IBeam" && (WinActive("ahk_exe chrome.exe") || WinActive("ahk_exe msedge.exe") || WinActive("ahk_exe firefox.exe") || WinActive("ahk_exe brave.exe") || WinActive("ahk_exe opera.exe"))
,:: {
    global IsVisible
    if !IsVisible {
        IsVisible := true
        MyGui.Show()
    } else {
        WinActivate(MyGui)
    }
    MsgInput.Focus()
}
#HotIf
EncodePowerShell(str) {
    bytes := StrPut(str, "UTF-16") - 2
    buf := Buffer(bytes)
    StrPut(str, buf, bytes // 2, "UTF-16")
    outLen := 0
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", bytes, "UInt", 0x40000001, "Ptr", 0, "UInt*", &outLen)
    outBuf := Buffer(outLen * 2)
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", bytes, "UInt", 0x40000001, "Ptr", outBuf, "UInt*", &outLen)
    return StrGet(outBuf, "UTF-16")
}

ConnectWS() {
    global PsPID, hStdInWr, hStdOutRd, Connected, ReadAccum
    DisconnectWS()
    ReadAccum := ""
    StatusText.Text := "Connecting..."
    StatusText.Opt("cF0AD4E")

    psScript := '
    (
        $ErrorActionPreference = "Stop"
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls13
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        $out = New-Object System.IO.StreamWriter([Console]::OpenStandardOutput(), $utf8)
        $out.AutoFlush = $true
        $in = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), $utf8)
        $ws = New-Object System.Net.WebSockets.ClientWebSocket
        $ct = [System.Threading.CancellationToken]::None
        try {
            $ws.ConnectAsync([Uri]"wss://arras-mesh-chat.arrasglobalchat.workers.dev", $ct).GetAwaiter().GetResult()
            $out.WriteLine("___OPEN___")
        } catch {
            $msg = if ($_.Exception.InnerException) { $_.Exception.InnerException.Message } else { $_.Exception.Message }
            $out.WriteLine("___ERR___:" + ($msg -replace "[\r\n]+", " "))
            exit
        }
        $buf = New-Object byte[] 32768
        $seg = New-Object System.ArraySegment[byte] -ArgumentList @(,$buf)
        $recvTask = $ws.ReceiveAsync($seg, $ct)
        $inTask = $in.ReadLineAsync()
        while ($ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
            if ($recvTask.IsCompleted) {
                $res = $recvTask.Result
                if ($res.MessageType -eq [System.Net.WebSockets.WebSocketMessageType]::Close) { break }
                $out.WriteLine($utf8.GetString($buf, 0, $res.Count))
                $recvTask = $ws.ReceiveAsync($seg, $ct)
            }
            if ($inTask.IsCompleted) {
                $line = $inTask.Result
                if ($null -eq $line) { break }
                if ($line.Length -gt 0) {
                    $b = $utf8.GetBytes($line)
                    $outSeg = New-Object System.ArraySegment[byte] -ArgumentList @(,$b)
                    $ws.SendAsync($outSeg, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, $ct).GetAwaiter().GetResult()
                }
                $inTask = $in.ReadLineAsync()
            }
            Start-Sleep -Milliseconds 15
        }
        $out.WriteLine("___CLOSE___")
    )'

    sa := Buffer(24, 0)
    NumPut("UInt", 24, sa, 0)
    NumPut("Int", 1, sa, 16)

    hStdOutWr := 0, hStdInRd := 0
    DllCall("CreatePipe", "Ptr*", &hStdOutRd, "Ptr*", &hStdOutWr, "Ptr", sa, "UInt", 0)
    DllCall("CreatePipe", "Ptr*", &hStdInRd,  "Ptr*", &hStdInWr,  "Ptr", sa, "UInt", 0)
    DllCall("SetHandleInformation", "Ptr", hStdOutRd, "UInt", 1, "UInt", 0)
    DllCall("SetHandleInformation", "Ptr", hStdInWr,  "UInt", 1, "UInt", 0)

    si := Buffer(104, 0)
    NumPut("UInt", 104, si, 0)
    NumPut("UInt", 0x00000101, si, 60)
    NumPut("UShort", 0, si, 64)
    NumPut("Ptr", hStdInRd,  si, 80)
    NumPut("Ptr", hStdOutWr, si, 88)
    NumPut("Ptr", hStdOutWr, si, 96)

    pi := Buffer(24, 0)
    cmd := "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand " EncodePowerShell(psScript)
    ok := DllCall("CreateProcess", "Ptr", 0, "Str", cmd, "Ptr", 0, "Ptr", 0, "Int", 1, "UInt", 0x08000000, "Ptr", 0, "Ptr", 0, "Ptr", si, "Ptr", pi)

    DllCall("CloseHandle", "Ptr", hStdInRd)
    DllCall("CloseHandle", "Ptr", hStdOutWr)

    if ok {
        PsPID := NumGet(pi, 16, "UInt")
        DllCall("CloseHandle", "Ptr", NumGet(pi, 0, "Ptr"))
        DllCall("CloseHandle", "Ptr", NumGet(pi, 8, "Ptr"))
        SetTimer(PollPipe, 30)
    } else {
        StatusText.Text := "Offline"
        StatusText.Opt("cD9534F")
    }
}

DisconnectWS() {
    global PsPID, hStdInWr, hStdOutRd, Connected, IsLoggedIn
    SetTimer(PollPipe, 0)
    Connected := false
    IsLoggedIn := false
    if hStdInWr
        DllCall("CloseHandle", "Ptr", hStdInWr), hStdInWr := 0
    if hStdOutRd
        DllCall("CloseHandle", "Ptr", hStdOutRd), hStdOutRd := 0
    if PsPID
        ProcessClose(PsPID), PsPID := 0
}

PollPipe() {
    global hStdOutRd, ReadAccum, Connected, IsLoggedIn, AdminPass
    if !hStdOutRd
        return

    avail := 0
    if !DllCall("PeekNamedPipe", "Ptr", hStdOutRd, "Ptr", 0, "UInt", 0, "Ptr", 0, "UInt*", &avail, "Ptr", 0) {
        DisconnectWS()
        StatusText.Text := "Reconnecting..."
        StatusText.Opt("cD9534F")
        SetTimer(ConnectWS, -3000)
        return
    }
    if (avail = 0)
        return

    buf := Buffer(avail + 1, 0)
    read := 0
    DllCall("ReadFile", "Ptr", hStdOutRd, "Ptr", buf, "UInt", avail, "UInt*", &read, "Ptr", 0)
    if (read > 0) {
        ReadAccum .= StrGet(buf, read, "UTF-8")
        while (pos := InStr(ReadAccum, "`n")) {
            line := Trim(SubStr(ReadAccum, 1, pos - 1), "`r`n")
            ReadAccum := SubStr(ReadAccum, pos + 1)
            if (line = "___OPEN___") {
                Connected := true
                StatusText.Text := "Online"
                StatusText.Opt("c5CB85C")
                if (AdminPass != "")
                    SendRawWS('{"type":"login","password":"' JsonEscape(AdminPass) '"}')
            } else if (SubStr(line, 1, 9) = "___ERR___" || line = "___CLOSE___") {
                if (StrLen(line) > 10)
                    AddSystemMsg("WS Error: " SubStr(line, 11))
                DisconnectWS()
                StatusText.Text := "Reconnecting..."
                StatusText.Opt("cD9534F")
                SetTimer(ConnectWS, -3000)
                return
            } else if (line != "") {
                HandleIncomingPacket(line)
            }
        }
    }
}
CssToBgr(col) {
    static named := Map(
        "red", 0x0000FF, "green", 0x008000, "blue", 0xFF0000, "cyan", 0xFFFF00,
        "aqua", 0xFFFF00, "yellow", 0x00FFFF, "gold", 0x00D7FF, "orange", 0x00A5FF,
        "lime", 0x00FF00, "magenta", 0xFF00FF, "fuchsia", 0xFF00FF, "pink", 0xCBC0FF,
        "purple", 0x800080, "violet", 0xEE82EE, "white", 0xFFFFFF, "silver", 0xC0C0C0,
        "gray", 0x808080, "grey", 0x808080, "coral", 0x507FFF, "crimson", 0x3C14DC
    )
    c := StrLower(Trim(col))
    if named.Has(c)
        return named[c]
    if RegExMatch(c, "^#?([0-9a-f]{3})$", &m) {
        h := m[1]
        c := "#" SubStr(h,1,1) SubStr(h,1,1) SubStr(h,2,1) SubStr(h,2,1) SubStr(h,3,1) SubStr(h,3,1)
    }
    if RegExMatch(c, "^#?([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$", &m)
        return ("0x" m[3] m[2] m[1]) + 0
    return 0x66D1FF
}

AppendRich(txt, bgrColor := 0xE6E6E6, bold := false, italic := false) {
    len := DllCall("user32\GetWindowTextLengthW", "Ptr", ChatLog.Hwnd, "Int")
    SendMessage(0x00B1, len, len, ChatLog)

    cf := Buffer(60, 0)
    NumPut("UInt", 60, cf, 0)
    NumPut("UInt", 0x40000003, cf, 4)
    effects := (bold ? 1 : 0) | (italic ? 2 : 0)
    NumPut("UInt", effects, cf, 8)
    NumPut("UInt", bgrColor, cf, 20)
    SendMessage(0x0444, 1, cf, ChatLog)

    SendMessage(0x00C2, 0, StrPtr(txt), ChatLog)
    DllCall("user32\ShowScrollBar", "Ptr", ChatLog.Hwnd, "Int", 1, "Int", 0)
    SendMessage(0x0115, 7, 0, ChatLog)
}

AddSystemMsg(txt) {
    if (DllCall("user32\GetWindowTextLengthW", "Ptr", ChatLog.Hwnd, "Int") > 0)
        AppendRich("`r`n")
    AppendRich(txt, 0xDEC05B, false, true)
}

AddChatMsg(sandbox, user, color, isAdmin, text) {
    if (DllCall("user32\GetWindowTextLengthW", "Ptr", ChatLog.Hwnd, "Int") > 0)
        AppendRich("`r`n")
    AppendRich("[" sandbox "] ", 0xAAAAAA)
    if (isAdmin)
        AppendRich("[OWNER] ", 0x4F53D9, true)
    AppendRich(user ": ", CssToBgr(color), true)
    AppendRich(text, 0xF2F2F2)
}

JsonGet(json, key) {
    if RegExMatch(json, '"' key '"\s*:\s*"((?:[^"\\]|\\.)*)"', &m) {
        val := m[1]
        val := StrReplace(val, '\"', '"')
        val := StrReplace(val, "\\", "\")
        val := StrReplace(val, "\n", " ")
        return val
    }
    if RegExMatch(json, '"' key '"\s*:\s*(true|false|\d+)', &m)
        return m[1]
    return ""
}

JsonEscape(str) {
    str := StrReplace(str, "\", "\\")
    str := StrReplace(str, '"', '\"')
    str := StrReplace(str, "`r", "")
    str := StrReplace(str, "`n", " ")
    return str
}

SendRawWS(utf8Text) {
    global hStdInWr, Connected
    if !Connected || !hStdInWr
        return false
    line := utf8Text "`n"
    bytes := StrPut(line, "UTF-8") - 1
    buf := Buffer(bytes)
    StrPut(line, buf, bytes, "UTF-8")
    written := 0
    return DllCall("WriteFile", "Ptr", hStdInWr, "Ptr", buf, "UInt", bytes, "UInt*", &written, "Ptr", 0)
}

HandleIncomingPacket(raw) {
    global IsLoggedIn
    pktType := JsonGet(raw, "type")

    if (pktType = "history") {
        ChatLog.Text := ""
        pos := 1
        while (pos := RegExMatch(raw, "\{[^{}]+\}", &m, pos)) {
            item := m[0]
            u := JsonGet(item, "user")
            s := JsonGet(item, "sandbox")
            c := JsonGet(item, "color")
            t := JsonGet(item, "text")
            adm := (JsonGet(item, "isAdmin") = "true")
            if (u != "" && t != "")
                AddChatMsg(s, u, c, adm, t)
            pos += m.Len
        }
    } else if (pktType = "chat") {
        AddChatMsg(JsonGet(raw, "sandbox"), JsonGet(raw, "user"), JsonGet(raw, "color"), JsonGet(raw, "isAdmin") = "true", JsonGet(raw, "text"))
    } else if (pktType = "login_success") {
        IsLoggedIn := true
        AddSystemMsg("Logged in as [OWNER].")
    } else if (pktType = "clear") {
        ChatLog.Text := ""
        AddSystemMsg("Chat history wiped by an admin.")
    } else if (pktType = "system") {
        AddSystemMsg(JsonGet(raw, "text"))
    }
}

SendChatMessage(*) {
    global Nickname, NickColor, SandboxName, AdminPass, IsLoggedIn, ConfigFile
    text := Trim(MsgInput.Value)
    if (text = "")
        return
    MsgInput.Value := ""

    if (SubStr(text, 1, 1) = "/") {
        parts := StrSplit(text, " ", , 2)
        cmd := StrLower(parts[1])
        arg := parts.Length > 1 ? Trim(parts[2]) : ""

        if (cmd = "/help" || cmd = "/?") {
            extra := IsLoggedIn ? " | /admin-clear | /logout" : ""
            AddSystemMsg("Commands: /nick <name> | /sandbox <tag> | /color <hex> | /clear | /playersactive" extra)
        } else if (cmd = "/nick") {
            if (arg = "") {
                AddSystemMsg("Usage: /nick <name> (Current: " Nickname ")")
            } else {
                Nickname := SubStr(arg, 1, 24)
                IniWrite(Nickname, ConfigFile, "User", "Nickname")
                AddSystemMsg("Nickname saved as: " Nickname)
            }
        } else if (cmd = "/sandbox") {
            if (arg = "") {
                AddSystemMsg("Usage: /sandbox <tag> (Current: " SandboxName ")")
            } else {
                SandboxName := SubStr(arg, 1, 24)
                IniWrite(SandboxName, ConfigFile, "User", "Sandbox")
                AddSystemMsg("Sandbox tag set to: " SandboxName)
            }
        } else if (cmd = "/color") {
            if (arg = "") {
                AddSystemMsg("Usage: /color <hex/name> (Current: " NickColor ")")
            } else {
                NickColor := arg
                IniWrite(NickColor, ConfigFile, "User", "Color")
                AddSystemMsg("Name color saved as: " NickColor)
            }
        } else if (cmd = "/clear") {
            ChatLog.Text := ""
            AddSystemMsg("Chat cleared.")
        } else if (cmd = "/playersactive") {
            SendRawWS('{"type":"players_active"}')
        } else if (cmd = "/login") {
            if (arg = "") {
                AddSystemMsg("Usage: /login <password>")
            } else {
                AdminPass := arg
                IniWrite(AdminPass, ConfigFile, "User", "AdminPass")
                SendRawWS('{"type":"login","password":"' JsonEscape(AdminPass) '"}')
            }
        } else if (cmd = "/logout") {
            AdminPass := ""
            IsLoggedIn := false
            IniDelete(ConfigFile, "User", "AdminPass")
            AddSystemMsg("Admin login cleared.")
        } else if (cmd = "/admin-clear") {
            SendRawWS('{"type":"admin_clear","password":"' JsonEscape(arg) '"}')
        } else {
            AddSystemMsg("Unknown command: " cmd ". Type /help")
        }
        return
    }

    payload := '{"user":"' JsonEscape(Nickname) '","color":"' JsonEscape(NickColor) '","sandbox":"' JsonEscape(SandboxName) '","text":"' JsonEscape(text) '"}'
    SendRawWS(payload)
}

SetTimer(ConnectWS, -100)
OnExit((*) => DisconnectWS())
