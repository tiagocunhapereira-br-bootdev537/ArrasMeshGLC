// ==UserScript==
// @name         Arras Mesh Global Chat
// @namespace    https://github.com
// @version      1.4.0
// @description  Lightweight, open-source cross-server global chat overlay for Arras.io sandboxes (#wpd, #wpa, and more).
// @author       ArrasMesh
// @match        https://*.arras.io/*
// @grant        none
// @run-at       document-idle
// @license      AGPL-3.0-or-later
// ==/UserScript==

(() => {
  const WS_URL = "wss://arras-mesh-chat.arrasglobalchat.workers.dev";

  const style = document.createElement("style");
  style.textContent = `
    #amc-log { scrollbar-width: none; -ms-overflow-style: none; }
    #amc-log::-webkit-scrollbar { display: none; }
  `;
  document.head.appendChild(style);

  const box = document.createElement("div");
  box.style.cssText = "position:fixed;bottom:14px;left:14px;width:320px;background:rgba(15,15,20,0.85);color:#fff;font:12px sans-serif;border-radius:8px;padding:8px;z-index:99999;backdrop-filter:blur(4px);border:1px solid rgba(255,255,255,0.15)";
  box.innerHTML = `
    <div style="display:flex;justify-content:space-between;font-weight:bold;margin-bottom:4px;color:#5bc0de">
      <span>Arras Mesh Global Chat</span>
      <span id="amc-status" style="color:#f0ad4e">Connecting...</span>
    </div>
    <div id="amc-log" style="height:130px;overflow-y:auto;margin-bottom:6px;word-wrap:break-word"></div>
    <input id="amc-in" placeholder="Press ',' to chat | /help (Alt+G to hide)..." maxlength="200" style="width:100%;box-sizing:border-box;background:rgba(0,0,0,0.5);border:1px solid #444;color:#fff;padding:5px;border-radius:4px;outline:none" />
  `;
  document.body.appendChild(box);

  const log = box.querySelector("#amc-log");
  const input = box.querySelector("#amc-in");
  const status = box.querySelector("#amc-status");

  let nickname = localStorage.getItem("amc_custom_name") || "Unnamed";
  let nickColor = localStorage.getItem("amc_custom_color") || "#ffd166";
  let savedAdminPass = localStorage.getItem("amc_admin_pass") || "";
  let isLoggedIn = false;

  input.addEventListener("keydown", (e) => e.stopPropagation());
  window.addEventListener("keydown", (e) => {
    if (e.altKey && e.key.toLowerCase() === "g") {
      e.preventDefault();
      box.style.display = box.style.display === "none" ? "block" : "none";
      if (box.style.display === "block") input.focus();
      return;
    }

    const activeTag = document.activeElement?.tagName;
    if (e.key === "," && activeTag !== "INPUT" && activeTag !== "TEXTAREA") {
      e.preventDefault();
      box.style.display = "block";
      input.focus();
    }
  });

  function appendAndScroll(el) {
    const isAtBottom = log.scrollHeight - log.clientHeight <= log.scrollTop + 25;
    log.appendChild(el);
    if (isAtBottom) {
      log.scrollTop = log.scrollHeight;
    }
  }

  function addSystemMsg(text) {
    const row = document.createElement("div");
    row.style.cssText = "margin-bottom:3px;color:#5bc0de;font-style:italic";
    row.textContent = text;
    appendAndScroll(row);
  }

  function addMsg(m) {
    const row = document.createElement("div");
    row.style.marginBottom = "3px";
    const nameColor = m.color || (m.user === nickname ? nickColor : "#ffd166");
    const ownerBadge = m.isAdmin
      ? `<span style="background:#d9534f;color:#fff;font-weight:bold;padding:1px 4px;border-radius:3px;font-size:10px;margin-right:3px">[OWNER]</span>`
      : "";

    row.innerHTML = `<span style="color:#aaa">[${m.sandbox}]</span> ${ownerBadge}<b style="color:${nameColor}"></b> `;
    row.querySelector("b").textContent = `${m.user}:`;
    row.appendChild(document.createTextNode(" " + m.text));
    appendAndScroll(row);
  }

  let ws;
  function connect() {
    ws = new WebSocket(WS_URL);
    ws.onopen = () => {
      status.textContent = "Online";
      status.style.color = "#5cb85c";
      if (savedAdminPass) {
        ws.send(JSON.stringify({ type: "login", password: savedAdminPass }));
      }
    };
    ws.onmessage = (e) => {
      const data = JSON.parse(e.data);
      if (data.type === "history") {
        log.innerHTML = "";
        data.messages.forEach(addMsg);
        log.scrollTop = log.scrollHeight;
      }
      if (data.type === "chat") addMsg(data.message);
      if (data.type === "login_success") {
        isLoggedIn = true;
        addSystemMsg("Logged in as [OWNER].");
      }
      if (data.type === "clear") {
        log.innerHTML = "";
        addSystemMsg("Chat history wiped by an admin.");
      }
      if (data.type === "system") addSystemMsg(data.text);
    };
    ws.onclose = () => {
      isLoggedIn = false;
      status.textContent = "Reconnecting...";
      status.style.color = "#d9534f";
      setTimeout(connect, 3000);
    };
  }
  connect();

  function isValidColor(str) {
    const s = new Option().style;
    s.color = str;
    return s.color !== "";
  }

  function handleCommand(raw) {
    const [cmd, ...args] = raw.split(/\s+/);
    const lowerCmd = cmd.toLowerCase();

    if (lowerCmd === "/help" || lowerCmd === "/?") {
      const adminHelp = isLoggedIn ? " | /admin-clear | /logout" : "";
      addSystemMsg(`Commands: /nick <name> | /color <hex/name> | /clear | /playersactive${adminHelp}`);
      return true;
    }

    if (lowerCmd === "/nick") {
      const newNick = args.join(" ").trim().slice(0, 24);
      if (!newNick) {
        addSystemMsg(`Usage: /nick <name> (Current: ${nickname})`);
      } else {
        nickname = newNick;
        localStorage.setItem("amc_custom_name", nickname);
        addSystemMsg(`Nickname saved as: ${nickname}`);
      }
      return true;
    }

    if (lowerCmd === "/color") {
      const newColor = args.join("").trim();
      if (!newColor) {
        addSystemMsg(`Usage: /color <hex or color name> (e.g. #ff5555 or cyan)`);
      } else if (!isValidColor(newColor)) {
        addSystemMsg(`Invalid color: "${newColor}". Try a hex code (#ff00aa) or CSS color name.`);
      } else {
        nickColor = newColor;
        localStorage.setItem("amc_custom_color", nickColor);
        addSystemMsg(`Name color updated to: ${nickColor}`);
      }
      return true;
    }

    if (lowerCmd === "/clear") {
      log.innerHTML = "";
      addSystemMsg("Chat cleared.");
      return true;
    }

    if (lowerCmd === "/playersactive") {
      if (ws?.readyState === 1) {
        ws.send(JSON.stringify({ type: "players_active" }));
      }
      return true;
    }

    if (lowerCmd === "/login") {
      const password = args.join(" ").trim();
      if (!password) {
        addSystemMsg("Usage: /login <password>");
      } else {
        savedAdminPass = password;
        localStorage.setItem("amc_admin_pass", password);
        if (ws?.readyState === 1) {
          ws.send(JSON.stringify({ type: "login", password }));
        }
      }
      return true;
    }

    if (lowerCmd === "/logout") {
      savedAdminPass = "";
      isLoggedIn = false;
      localStorage.removeItem("amc_admin_pass");
      addSystemMsg("Admin login cleared locally.");
      return true;
    }

    if (lowerCmd === "/admin-clear") {
      const password = args.join(" ").trim();
      if (ws?.readyState === 1) {
        ws.send(JSON.stringify({ type: "admin_clear", password }));
      }
      return true;
    }

    if (raw.startsWith("/")) {
      addSystemMsg(`Unknown command: ${cmd}. Type /help for options.`);
      return true;
    }

    return false;
  }

  input.addEventListener("keydown", (e) => {
    if (e.key === "Enter" && input.value.trim()) {
      const text = input.value.trim();
      input.value = "";

      if (handleCommand(text)) return;

      if (ws?.readyState === 1) {
        ws.send(JSON.stringify({
          user: nickname,
          color: nickColor,
          sandbox: location.hash.replace("#", "") || "Lobby",
          text
        }));
        log.scrollTop = log.scrollHeight;
      }
    }
  });
})();
