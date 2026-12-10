"""Optional real terminal UI smoke test (Linux/macOS, Python pexpect)."""
from pathlib import Path
import json, os, tempfile, time
import pexpect

root = Path(__file__).resolve().parents[1]
nvim = os.environ.get("NVIM_BIN", "nvim")
with tempfile.TemporaryDirectory() as d:
    tmp=Path(d)
    src=tmp/"x test.lua"; src.write_text("local sample = 42\n")
    init=tmp/"init.lua"; output=tmp/"snapshot.json"
    init.write_text("""
vim.opt.rtp:prepend(%s)
local snapshot=%s
function JieqiTestSnapshot()
  local data={name=vim.api.nvim_buf_get_name(0), mode=vim.api.nvim_get_mode().mode,
    ft=vim.bo.filetype, lines=vim.api.nvim_buf_get_lines(0,0,-1,false), floats={}}
  for _,win in ipairs(vim.api.nvim_list_wins()) do
    local cfg=vim.api.nvim_win_get_config(win)
    if cfg.relative~="" then
      data.floats[#data.floats+1]={focus=cfg.focusable,
        text=vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win),0,-1,false)}
    end
  end
  vim.fn.writefile({vim.json.encode(data)},snapshot)
end
vim.ui.input=function(_,cb) cb(%s) end
require('jieqi').setup({date_provider=function() return "2026-12-22" end, reminder_ms=5000,
  events={{name="甲的纪念日",date="12-22",art={"◎"}}}})
"""%(json.dumps(str(root)),json.dumps(str(output)),json.dumps(str(src))),encoding="utf-8")
    env={**os.environ,"XDG_STATE_HOME":str(tmp/"state"),"XDG_DATA_HOME":str(tmp/"data"),"XDG_CACHE_HOME":str(tmp/"cache"),"XDG_CONFIG_HOME":str(tmp/"config"),"TERM":"xterm-256color"}
    def run(args,fn):
        child=pexpect.spawn(nvim,["-u",str(init),"-i","NONE",*args],env=env,dimensions=(34,100),timeout=3,encoding="utf-8",codec_errors="replace")
        try:
            child.expect_exact("冬至数九")
            fn(child)
        finally:
            child.close(force=True)
    def snap(child, command="JieqiTestSnapshot()"):
        output.unlink(missing_ok=True)
        child.send(":lua "+command+"\r")
        deadline=time.monotonic()+2
        while time.monotonic()<deadline:
            if output.exists():
                try: return json.loads(output.read_text())
                except (ValueError,OSError): pass
            time.sleep(0.02)
        raise AssertionError("No snapshot for "+command)
    def blank(child):
        a=snap(child)
        assert a["ft"]=="jieqi" and "节序 · 欢迎" in "\n".join(a["lines"]) and "◎" in "\n".join(a["lines"]),a
        child.send("f")
        assert snap(child)["name"]==str(src)
    def file_open(child):
        a=snap(child)
        assert a["name"]==str(src) and a["lines"]==["local sample = 42"],a
        assert len(a["floats"])==1 and not a["floats"][0]["focus"],a
        assert "甲的纪念日" in "\n".join(a["floats"][0]["text"]),a
        child.send(":lua vim.defer_fn(function() local p=require('jieqi.popup'); p.reset(); p.maybe(require('jieqi').context()); JieqiTestSnapshot() end,300)\r")
        output.unlink(missing_ok=True)
        child.send("i")
        time.sleep(0.45)
        a=json.loads(output.read_text())
        assert a["mode"]=="i" and not a["floats"],a
        child.send("\x1b")
        time.sleep(0.10)
        assert len(snap(child)["floats"])==1
    run([],blank)
    run([str(src)],file_open)
print("Jieqi: both terminal UI scenarios passed")
