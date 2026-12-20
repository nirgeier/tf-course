#!/usr/bin/env python3
"""Build the Terraform Workshop static site for the Terraform course.

Replicates the look of https://devops-courses.vercel.app/terraform-labs
(dark indigo theme, topbar brand, hero with the Terraform logo,
topic chips, info band, numbered lab cards; lab pages with sidenav,
code blocks + copy buttons, notes) using this course's own content:
content/lessons + content/tasks + chapters.json.

Output:  site/  (pure static HTML + one CSS file; serve with any web server)
Regenerate:  python3 build-site.py
"""
import html
import json
import os
import re
import shutil
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONTENT = HERE / "content"
OUT = HERE / "site"
CSS_SRC = HERE / "assets" / "codewizard.css"    # captured from the deployed site
TITLE = "Terraform Course - Hands-On Labs"
KICKER = "TerraformLabs · The complete lab series"

TERRAFORM_SVG = ('<svg role="img" width="30" height="30" viewBox="0 0 24 24" '
    'fill="#7B42BC" xmlns="http://www.w3.org/2000/svg" aria-label="Terraform logo" '
    'style="flex-shrink:0"><title>Terraform</title><path d="M1.44 0v7.575l6.561 '
    '3.79V3.787zm21.12 4.227l-6.561 3.791v7.574l6.56-3.787zM8.72 4.23v7.575l6.561 '
    '3.787V8.018zm0 8.405v7.575L15.28 24v-7.578z"></path></svg>')
def topbar(root: str = "") -> str:
    return f'''<header class="topbar"><div class="wrap">
<a class="brand" aria-label="Terraform Workshop portal" href="{root}index.html">
<span class="brand-text">Terraform Workshop <small>by Nir Geier</small></span></a>
<nav class="nav-icons" aria-label="Main">
<a class="portal-link" href="{root}index.html">Portal</a>
<a href="https://github.com/nirgeier/tf-course" target="_blank" rel="noopener" class="icon-link" aria-label="GitHub" title="GitHub"><svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 .5C5.65.5.5 5.65.5 12c0 5.08 3.29 9.39 7.86 10.91.58.11.79-.25.79-.55v-1.94c-3.2.7-3.87-1.54-3.87-1.54-.52-1.33-1.28-1.69-1.28-1.69-1.04-.71.08-.7.08-.7 1.15.08 1.76 1.19 1.76 1.19 1.03 1.76 2.69 1.25 3.35.96.1-.75.4-1.25.72-1.54-2.55-.29-5.24-1.28-5.24-5.68 0-1.26.45-2.28 1.19-3.09-.12-.29-.52-1.46.11-3.05 0 0 .97-.31 3.17 1.18a11 11 0 015.78 0c2.2-1.49 3.16-1.18 3.16-1.18.63 1.59.24 2.76.12 3.05.74.81 1.18 1.83 1.18 3.09 0 4.41-2.69 5.38-5.25 5.67.41.35.77 1.05.77 2.12v3.14c0 .31.21.67.8.55A11.51 11.51 0 0023.5 12C23.5 5.65 18.35.5 12 .5z"></path></svg></a>
<a href="https://www.linkedin.com/in/nirgeier/" target="_blank" rel="noopener" class="icon-link" aria-label="LinkedIn" title="LinkedIn"><svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M4.98 3.5C4.98 4.88 3.87 6 2.5 6S0 4.88 0 3.5 1.12 1 2.5 1s2.48 1.12 2.48 2.5zM.22 8.16h4.56V23H.22V8.16zM8.34 8.16h4.37v2.02h.06c.61-1.16 2.1-2.38 4.32-2.38 4.62 0 5.47 3.04 5.47 7v8.2h-4.55v-7.27c0-1.73-.03-3.96-2.41-3.96-2.42 0-2.79 1.89-2.79 3.84V23H8.34V8.16z"></path></svg></a>
<a href="https://discord.gg/U6xW23Ss" target="_blank" rel="noopener" class="icon-link" aria-label="Discord" title="Discord"><svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M20.32 4.37a19.8 19.8 0 00-4.89-1.52.07.07 0 00-.08.04c-.21.38-.44.87-.6 1.25-1.84-.27-3.67-.27-5.47 0-.16-.39-.4-.87-.61-1.25a.08.08 0 00-.08-.04c-1.71.3-3.35.81-4.89 1.52a.07.07 0 00-.03.03C.53 9.05-.32 13.58.1 18.06c0 .02.01.04.03.06a19.9 19.9 0 006 3.03.08.08 0 00.08-.03c.46-.63.87-1.3 1.22-2a.08.08 0 00-.04-.11 13.1 13.1 0 01-1.87-.89.08.08 0 01-.01-.13c.13-.09.25-.19.37-.29a.07.07 0 01.08-.01c3.93 1.8 8.18 1.8 12.06 0a.07.07 0 01.08.01c.12.1.24.2.37.29a.08.08 0 01-.01.13c-.6.35-1.22.64-1.87.88a.08.08 0 00-.04.12c.36.7.77 1.36 1.22 2a.08.08 0 00.08.02 19.84 19.84 0 006.03-3.03.08.08 0 00.03-.06c.5-5.18-.84-9.68-3.55-13.66a.06.06 0 00-.03-.03zM8.02 15.33c-1.18 0-2.16-1.08-2.16-2.42 0-1.33.96-2.42 2.16-2.42 1.21 0 2.18 1.1 2.16 2.42 0 1.34-.96 2.42-2.16 2.42zm7.97 0c-1.18 0-2.15-1.08-2.15-2.42 0-1.33.95-2.42 2.15-2.42 1.21 0 2.18 1.1 2.16 2.42 0 1.34-.96 2.42-2.16 2.42z"></path></svg></a>
<a href="https://wa.me/972548122310" target="_blank" rel="noopener" class="icon-link" aria-label="WhatsApp" title="WhatsApp"><svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M17.47 14.38c-.3-.15-1.76-.87-2.03-.97-.27-.1-.47-.15-.67.15-.2.3-.77.97-.94 1.17-.17.2-.35.22-.64.07-.3-.15-1.26-.46-2.39-1.47-.88-.79-1.48-1.76-1.65-2.06-.17-.3-.02-.46.13-.61.13-.13.3-.35.44-.52.15-.17.2-.3.3-.5.1-.2.05-.37-.02-.52-.08-.15-.67-1.62-.92-2.22-.24-.58-.49-.5-.67-.51h-.57c-.2 0-.51.07-.78.36-.27.3-1.02 1-1.02 2.43s1.05 2.81 1.2 3c.15.2 2.07 3.16 5 4.43.7.3 1.25.48 1.68.62.7.22 1.34.19 1.85.11.56-.08 1.73-.71 1.97-1.39.24-.68.24-1.26.17-1.39-.07-.12-.27-.2-.57-.35z"></path></svg></a>
</nav></div></header>'''

FOOTER = '''<footer class="footer"><div class="wrap">
<div class="social">
<a href="https://github.com/nirgeier" target="_blank" rel="noopener" title="GitHub">GitHub</a>
<a href="https://www.linkedin.com/in/nirgeier/" target="_blank" rel="noopener" title="LinkedIn">LinkedIn</a>
<a href="https://discord.gg/U6xW23Ss" target="_blank" rel="noopener" title="Discord">Discord</a>
<a href="https://wa.me/972548122310" target="_blank" rel="noopener" title="WhatsApp">WhatsApp</a>
<a href="mailto:nirgeier@gmail.com" rel="noopener" title="nirgeier@gmail.com">nirgeier@gmail.com</a>
</div>
<div class="copyright">©2021-2026 Nir Geier</div>
</div></footer>'''

JS = '''<script>
// copy buttons
document.addEventListener('click',function(e){
  var b=e.target.closest('.copy-btn');if(!b)return;
  var wrap=b.closest('.code-wrap');if(!wrap)return;
  var code=wrap.querySelector('code');if(!code)return;
  navigator.clipboard.writeText(code.innerText).then(function(){
    b.textContent='Copied';b.classList.add('is-copied');
    setTimeout(function(){b.textContent='Copy';b.classList.remove('is-copied')},1500);
  });
});
// sidenav toggle (left menu)
document.addEventListener('click',function(e){
  var t=e.target.closest('button.sidebar-toggle[aria-controls="course-sidenav"]');
  if(!t)return;
  var nav=document.getElementById('course-sidenav');if(!nav)return;
  var shell=document.querySelector('.course-shell');
  var open=nav.hasAttribute('hidden');
  if(open){nav.removeAttribute('hidden');if(shell)shell.classList.add('is-open');
    t.classList.add('is-open');t.setAttribute('aria-expanded','true');
    t.setAttribute('aria-label','Close navigation menu');t.title='Close navigation menu';}
  else{nav.setAttribute('hidden','');if(shell)shell.classList.remove('is-open');
    t.classList.remove('is-open');t.setAttribute('aria-expanded','false');
    t.setAttribute('aria-label','Open navigation menu');t.title='Open navigation menu';}
});
// task expand/collapse + progress (checkboxes persisted in localStorage)
(function(){
  var items=[].slice.call(document.querySelectorAll('.task-item'));
  if(!items.length)return;
  var key='tf-course-tasks:'+location.pathname;
  var done={};
  try{done=JSON.parse(localStorage.getItem(key))||{};}catch(e){done={};}
  function count(){
    var n=items.filter(function(li){return li.classList.contains('is-done');}).length;
    var c=document.querySelector('.tasks-count');
    if(c)c.textContent=n+'/'+items.length+' tasks completed';
  }
  function save(){try{localStorage.setItem(key,JSON.stringify(done));}catch(e){}}
  items.forEach(function(li){
    var box=li.querySelector('.task-check');
    var tog=li.querySelector('.task-toggle');
    var body=li.querySelector('.task-body');
    var id=li.getAttribute('data-task-id')||li.querySelector('.task-title').textContent.trim();
    if(done[id]){li.classList.add('is-done');if(box)box.checked=true;}
    if(tog&&body)tog.addEventListener('click',function(){
      var open=body.hasAttribute('hidden');
      if(open){body.removeAttribute('hidden');tog.setAttribute('aria-expanded','true');}
      else{body.setAttribute('hidden','');tog.setAttribute('aria-expanded','false');}
    });
    if(box)box.addEventListener('change',function(){
      li.classList.toggle('is-done',box.checked);
      if(box.checked)done[id]=1;else delete done[id];
      save();count();
    });
  });
  var reset=document.querySelector('.reset-btn');
  if(reset)reset.addEventListener('click',function(){
    done={};save();
    items.forEach(function(li){li.classList.remove('is-done');
      var b=li.querySelector('.task-check');if(b)b.checked=false;});
    count();
  });
  count();
})();
// labs / tasks tabs (index page)
document.addEventListener('click',function(e){
  var b=e.target.closest('.tab-btn');if(!b)return;
  var name=b.getAttribute('data-tab');
  document.querySelectorAll('.tab-btn').forEach(function(x){x.classList.toggle('is-active',x===b);});
  ['labs','tasks'].forEach(function(n){
    var p=document.getElementById('tab-'+n);
    if(p){if(n===name)p.removeAttribute('hidden');else p.setAttribute('hidden','');}
  });
});
</script>'''

# ---------------------------------------------------------------- markdown
def inline(md: str) -> str:
    s = html.escape(md, quote=False)
    s = re.sub(r"&lt;(https?://[^&\s]+)&gt;", r'<a href="\1">\1</a>', s)
    # protect code spans from the emphasis/link passes below
    codes = []

    def stash(m):
        codes.append(m.group(1))
        return f"\x00{len(codes) - 1}\x00"

    s = re.sub(r"`([^`]+)`", stash, s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"(?<!\*)\*([^*]+)\*(?!\*)", r"<em>\1</em>", s)
    s = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r'<a href="\2">\1</a>', s)
    s = re.sub(r"\x00(\d+)\x00", lambda m: f"<code>{codes[int(m.group(1))]}</code>", s)
    return s

def md_to_html(md: str):
    """Convert course markdown to HTML.

    Returns (html, toc) where toc is a list of (id, text) for h2 headings -
    the lab pages render it in the fixed right-hand 'On this page' menu.
    """
    lines = md.splitlines()
    out, i, n = [], 0, len(lines)
    toc = []
    h2_count = 0
    while i < n:
        ln = lines[i]
        # fenced code
        m = re.match(r"^(\s*)```(\w*)\s*$", ln)
        if m:
            indent, lang = m.group(1), m.group(2) or "text"
            buf = []
            i += 1
            while i < n and not re.match(r"^" + indent + r"```\s*$", lines[i]):
                buf.append(lines[i])
                i += 1
            i += 1
            code = html.escape("\n".join(buf), quote=False)
            out.append(
                f'<div class="code-wrap">'
                f'<button type="button" class="copy-btn copy-btn-right" aria-label="Copy code to clipboard">Copy</button>'
                f'<pre class="code-block"><code class="hljs language-{lang}">{code}</code></pre>'
                f'</div>')
            continue
        # blockquote note  ("> **Tip**" style)
        if ln.startswith(">"):
            buf = []
            while i < n and lines[i].startswith(">"):
                buf.append(lines[i].lstrip("> ").strip())
                i += 1
            text = " ".join(x for x in buf if x)
            m2 = re.match(r"^\*\*(.+?)\*\*\s*(.*)$", text)
            kind = (m2.group(1).lower() if m2 else "note")
            title, body = (m2.group(1), m2.group(2)) if m2 else ("Note", text)
            if kind not in ("note", "tip", "warning", "danger"):
                kind = "note"
            out.append(
                f'<div class="admonition {kind}"><div class="admonition-title">'
                f'{inline(title)}</div><div class="admonition-body">{inline(body)}</div></div>')
            continue
        # table
        if "|" in ln and i + 1 < n and re.match(r"^\s*\|?[\s:|-]+\|?\s*$", lines[i + 1]):
            buf = [ln, lines[i + 1]]
            i += 2
            while i < n and "|" in lines[i]:
                buf.append(lines[i]); i += 1
            rows = [r for r in buf if not re.match(r"^\s*\|?[\s:|-]+\|?\s*$", r)]
            head = [c.strip() for c in rows[0].strip().strip("|").split("|")]
            t = ['<table><thead><tr>']
            t += [f"<th>{inline(c)}</th>" for c in head]
            t.append("</tr></thead><tbody>")
            for r in rows[1:]:
                cells = [c.strip() for c in r.strip().strip("|").split("|")]
                t.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in cells) + "</tr>")
            t.append("</tbody></table>")
            out.append("".join(t))
            continue
        # headings
        m = re.match(r"^(#{1,6})\s+(.*)$", ln)
        if m:
            lvl, text = len(m.group(1)), m.group(2).strip()
            num = re.match(r"^(\d+)\.\s+(.*)$", text)
            if num:
                text = num.group(2)
            hid = re.sub(r"[^A-Za-z0-9]+", "-", text).strip("-").lower()
            if lvl == 2:
                h2_count += 1
                toc.append((hid, text))
                out.append(f'<h2 id="{hid}"><span class="heading-num">{h2_count:02d}</span>'
                           f'{inline(text)}</h2>')
            else:
                out.append(f"<h{lvl}>{inline(text)}</h{lvl}>")
            i += 1
            continue
        # hr
        if re.match(r"^---\s*$", ln):
            out.append("<hr/>"); i += 1; continue
        # lists (nested items supported; soft-wrapped lines join the item)
        if re.match(r"^\s*[-*]\s+", ln) or re.match(r"^\s*\d+[.)]\s+", ln):
            ordered = bool(re.match(r"^\s*\d+[.)]\s+", ln))
            tag = "ol" if ordered else "ul"
            items = []  # each: [text, [subitem texts]]
            while i < n:
                cur = lines[i]
                m = re.match(r"^(\s*)([-*]|\d+[.)])\s+(.*)$", cur)
                if m:
                    indent, txt = len(m.group(1)), m.group(3)
                    if indent >= 2 and items:
                        items[-1][1].append(txt)
                    else:
                        items.append([txt, []])
                    i += 1
                    continue
                if cur.strip() == "":
                    # skip blanks only if another list item follows
                    j = i
                    while j < n and lines[j].strip() == "":
                        j += 1
                    if j < n and re.match(r"^\s*([-*]|\d+[.)])\s+", lines[j]):
                        i = j
                        continue
                    break
                # indented continuation line -> soft wrap of the last item
                if items and re.match(r"^\s{2,}\S", cur):
                    items[-1][0] += " " + cur.strip()
                    i += 1
                    continue
                break
            lis = []
            for txt, subs in items:
                sub = "".join(f"<li>{inline(s)}</li>" for s in subs)
                sub_html = f"<ul>{sub}</ul>" if sub else ""
                lis.append(f"<li>{inline(txt)}{sub_html}</li>")
            out.append(f"<{tag}>" + "".join(lis) + f"</{tag}>")
            continue
        # paragraph: join soft-wrapped lines until a blank line or block start
        if ln.strip():
            buf = [ln.strip()]
            i += 1
            while i < n:
                cur = lines[i]
                if not cur.strip():
                    break
                if re.match(r"^(#{1,6}\s|```|>|\s*([-*]|\d+[.)])\s|---\s*$)", cur):
                    break
                if "|" in cur and i + 1 < n and re.match(r"^\s*\|?[\s:|-]+\|?\s*$", lines[i + 1]):
                    break
                buf.append(cur.strip())
                i += 1
            out.append(f"<p>{inline(' '.join(buf))}</p>")
            continue
        i += 1
    return "\n".join(out), toc

# ---------------------------------------------------------------- pages
def slugify(title: str) -> str:
    s = re.sub(r"[^A-Za-z0-9]+", "-", title).strip("-")
    return s

def page(title: str, body: str, extra_head: str = "", root: str = "") -> str:
    return f'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1"/>
<title>{html.escape(title)}</title>
<link rel="preconnect" href="https://fonts.googleapis.com"/>
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin/>
<link href="https://fonts.googleapis.com/css?family=Mulish:300,400,700,800|JetBrains+Mono:400,700&amp;display=fallback" rel="stylesheet"/>
<link rel="stylesheet" href="{root}assets/codewizard.css"/>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/gh/highlightjs/cdn-release@11.9.0/build/styles/github-dark.min.css"/>
<style>
/* 4 fixed-width cards per row, equal width even when a chapter has fewer */
.grid.grid-4{{grid-template-columns:repeat(4,minmax(0,1fr))}}
@media (max-width:1100px){{.grid.grid-4{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
@media (max-width:640px){{.grid.grid-4{{grid-template-columns:1fr}}}}
/* yellow headers above the practice tasks */
h2.tasks-head{{color:#e0a458}}
/* labs / tasks tabs on the index page */
.tabs-bar{{display:flex;gap:8px;border-bottom:1px solid rgba(255,255,255,.14);margin:26px 0 18px}}
.tab-btn{{background:transparent;color:inherit;border:0;padding:10px 16px;font:inherit;cursor:pointer;opacity:.7;border-bottom:2px solid transparent}}
.tab-btn.is-active{{opacity:1;border-bottom-color:#7B42BC}}
.tab-count{{display:inline-block;min-width:20px;padding:1px 7px;margin-left:6px;border-radius:999px;background:rgba(123,66,188,.3);font-size:.8em}}
.task-card{{margin:10px 0;border:1px solid rgba(255,255,255,.12);border-radius:10px;padding:12px 16px;background:rgba(255,255,255,.03)}}
.task-card summary{{cursor:pointer;display:flex;justify-content:space-between;gap:12px;align-items:center}}
.task-card-title{{font-weight:700}}
.task-card-num{{color:#7B42BC;font-weight:800}}
.task-card-hint{{opacity:.5;font-size:.85em}}
.task-card-body{{margin-top:10px}}
.task-card-link{{margin-top:10px}}
/* yellow sub titles (lab titles on cards) */
.card h3,.card h3 a{{color:#f9b233}}
/* purple lab number labels - same as the active tab underline */
.card .meta{{color:#7B42BC}}
/* right "On this page" menu: fixed to the far right, clear of the
   toggle-buttons row; the buttons stay at the content column's left */
.lab-toc{{right:24px;top:160px;max-height:calc(100vh - 190px)}}
.course-shell.has-extra .lab-toc{{top:160px;max-height:calc(100vh - 190px)}}
/* toggle buttons: left-aligned, away from the right-hand menu */
.sidebar-row.has-extra{{justify-content:flex-start}}
</style>
{extra_head}
</head>
<body>
{topbar(root)}
{body}
{FOOTER}
<script src="https://cdn.jsdelivr.net/gh/highlightjs/cdn-release@11.9.0/build/highlight.min.js"></script>
<script>document.addEventListener('DOMContentLoaded',function(){{if(window.hljs)hljs.highlightAll();}});</script>
{JS}
</body>
</html>
'''

def build_index(lessons, chapters, tasks_by_lesson):
    cards = []
    for ch in chapters:
        cards.append(f'<div class="section"><div class="wrap"><h2>{html.escape(ch["title"])}</h2><div class="grid grid-4">')
        for lid in ch["lessons"]:
            l = lessons[lid - 1]
            slug = f'{lid:02d}-{slugify(l["title"])}'
            cards.append(
                f'<div class="card"><div class="meta">Lab {lid:02d}</div>'
                f'<h3><a href="labs/{slug}.html">{html.escape(l["title"])}</a></h3>'
                f'<p class="card-desc">{html.escape(l["summary"])}</p>'
                f'<div class="card-actions"><a class="btn" href="labs/{slug}.html">Open lab</a></div></div>')
        cards.append('</div></div></div>')
    task_items = []
    for tid in sorted(tasks_by_lesson):
        l = lessons[tid - 1]
        slug = f'{tid:02d}-{slugify(l["title"])}'
        for t in tasks_by_lesson[tid]:
            tf = CONTENT / t["details"]
            tmd = tf.read_text(encoding="utf-8") if tf.exists() else ""
            task_items.append(
                f'<details class="task-card"><summary>'
                f'<span class="task-card-title"><span class="task-card-num">Lab {tid:02d}</span> &middot; {html.escape(t["title"])}</span>'
                f'<span class="task-card-hint">expand</span></summary>'
                f'<div class="task-card-body">{task_fields(tmd)}</div>'
                f'<p class="task-card-link"><a class="btn" href="labs/{slug}.html">Open Lab {tid:02d}</a></p>'
                f'</details>')
    tabs_html, task_panel = "", ""
    if task_items:
        tabs_html = (
            '<section class="page-tabs"><div class="wrap"><div class="tabs-bar">'
            '<button type="button" class="tab-btn is-active" data-tab="labs">Labs</button>'
            f'<button type="button" class="tab-btn" data-tab="tasks">Tasks '
            f'<span class="tab-count">{len(task_items)}</span></button>'
            '</div></div></section>')
        task_panel = (
            '<div id="tab-tasks" hidden><div class="wrap">'
            '<h2 class="tasks-head">All tasks</h2>'
            + "".join(task_items) + '</div></div>')
    body = f'''<main>
<section class="hero"><div class="wrap">
<div class="kicker">{KICKER}</div>
<h1 style="display:flex;align-items:center;gap:12px">{TERRAFORM_SVG}<span>Learn <em>Terraform</em> by doing</span></h1>
<p>{len(lessons)} hands-on labs covering Terraform in depth: the CLI workflow, providers, variables, state, modules and workspaces - then a full infrastructure stack through the Kubernetes and Helm providers, drift, testing, CI/CD and a capstone AWS project.</p>
</div></section>
<section class="info-band"><div class="wrap info-grid">
<div class="info-item"><div class="k">Audience</div><div class="v">DevOps Engineers / Cloud Architects / Developers</div></div>
<div class="info-item"><div class="k">Format</div><div class="v">Each lab: in-depth guide + hands-on steps</div></div>
<div class="info-item"><div class="k">Hands-on</div><div class="v">Local install + local minikube cluster</div></div>
</div></section>
{tabs_html}
<div id="tab-labs">{''.join(cards)}</div>
{task_panel}
</main>'''
    return page(TITLE, body)

HAMBURGER_SVG = ('<svg width="16" height="16" viewBox="0 0 16 16" fill="none" aria-hidden="true">'
                 '<path d="M2 4h12M2 8h12M2 12h8" stroke="currentColor" stroke-width="2" '
                 'stroke-linecap="round"></path></svg>')
HOME_SVG = ('<svg width="16" height="16" viewBox="0 0 16 16" fill="none" aria-hidden="true">'
            '<path d="M8 2L2 7h2v6h3.5v-4h1v4H12V7h2L8 2z" stroke="currentColor" '
            'stroke-width="1.6" stroke-linejoin="round"></path></svg>')
# external-link icon for the Killercoda live-lab button
KILLER_SVG = ('<svg width="16" height="16" viewBox="0 0 16 16" fill="none" aria-hidden="true">'
              '<path d="M6.5 3.5h-3v9h9v-3M9.5 3.5h3v3M12.5 3.5 7.5 8.5" '
              'stroke="currentColor" stroke-width="1.6" stroke-linecap="round" '
              'stroke-linejoin="round"></path></svg>')
KILLER_URL = "https://killercoda.com/codewizard/scenario/TerraformAWSLabs"

def task_fields(tmd: str) -> str:
    """Render a task markdown file as task-field blocks (label + body)."""
    fields = []
    sections = re.split(r"^##\s+", tmd, flags=re.MULTILINE)
    for sec in sections[1:]:
        title, _, body = sec.partition("\n")
        title = title.strip()
        # exercise sub-headings inside a task become bold labels, not h3s
        body = re.sub(r"^###\s+(.+)$", r"**\1**", body, flags=re.MULTILINE)
        body_html, _ = md_to_html(body)
        if "solution" in title.lower():
            fields.append(
                f'<details class="task-solution"><summary>{html.escape(title)}</summary>'
                f'<div class="task-solution-body">{body_html}</div></details>')
        else:
            fields.append(
                f'<div class="task-field"><div class="task-label">{html.escape(title)}</div>'
                f'{body_html}</div>')
    if not fields:  # no sections - render the whole file as the description
        body_html, _ = md_to_html(tmd)
        fields.append(f'<div class="task-field"><div class="task-label">Task description</div>'
                      f'{body_html}</div>')
    return "".join(fields)

def build_lab(lid, lesson, lessons, chapters, prev_id, next_id):
    md = (CONTENT / lesson["file"]).read_text(encoding="utf-8")
    body_html, toc = md_to_html(md)
    # sidenav grouped by chapter
    nav = []
    for ch in chapters:
        nav.append(f'<div class="group"><div class="group-title">{html.escape(ch["title"])}</div>')
        for clid in ch["lessons"]:
            cl = lessons[clid - 1]
            cslug = f'{clid:02d}-{slugify(cl["title"])}'
            active = ' class="active"' if clid == lid else ''
            nav.append(f'<div><a{active} href="{cslug}.html">{clid:02d} {html.escape(cl["title"])}</a></div>')
        nav.append('</div>')
    # right-hand "On this page" menu
    toc_html = ""
    if toc:
        toc_items = "".join(
            f'<li><a href="#{hid}"><span class="toc-num">{num:02d}</span>{html.escape(text)}</a></li>'
            for num, (hid, text) in enumerate(toc, start=1))
        toc_html = (
            '<aside class="lab-toc" aria-label="On this page">'
            '<div class="lab-toc-title">On this page</div>'
            f'<a class="lab-toc-back" href="../index.html">{HOME_SVG}Back to course</a>'
            f'<ol>{toc_items}</ol></aside>')
    pager = []
    if prev_id:
        pl = lessons[prev_id - 1]
        pager.append(f'<a href="{prev_id:02d}-{slugify(pl["title"])}.html">'
                     f'<span class="dir">Previous</span>{html.escape(pl["title"])}</a>')
    else:
        pager.append('<span></span>')
    if next_id:
        nl = lessons[next_id - 1]
        pager.append(f'<a style="text-align:right" href="{next_id:02d}-{slugify(nl["title"])}.html">'
                     f'<span class="dir">Next</span>{html.escape(nl["title"])}</a>')
    body = f'''<main>
<section class="hero" style="padding:26px 0 20px"><div class="wrap">
<div style="display:flex;align-items:center;gap:12px;flex-wrap:wrap">{TERRAFORM_SVG}<span class="kicker" style="margin:0">Lab {lid:02d} &middot; TerraformLabs</span><h1 style="font-size:1.7rem;margin:0">{html.escape(lesson["title"])}</h1></div>
</div></section>
<div class="lab-layout"><div class="course-shell has-extra">
<div class="sidebar-row has-extra">
<button type="button" class="sidebar-toggle" aria-expanded="false" aria-controls="course-sidenav" aria-label="Open navigation menu" title="Open navigation menu"><span class="sidebar-toggle-icon">{HAMBURGER_SVG}</span><span class="sidebar-toggle-label">All labs</span></button>
<a class="sidebar-toggle sidebar-home" aria-label="Back to TerraformLabs main page" title="Back to TerraformLabs main page" href="../index.html"><span class="sidebar-toggle-icon">{HOME_SVG}</span><span class="sidebar-toggle-label">Back to course</span></a>
<a class="sidebar-toggle" href="{KILLER_URL}" target="_blank" rel="noreferrer" title="Run this lab live on Killercoda" aria-label="Run this lab live on Killercoda"><span class="sidebar-toggle-icon">{KILLER_SVG}</span><span class="sidebar-toggle-label">Live lab on Killercoda</span></a>
</div>
<div class="layout">
<nav class="sidebar-wrap" id="course-sidenav" hidden><aside class="sidenav" aria-label="Course navigation">{''.join(nav)}</aside></nav>
<div class="course-body"><div class="md"><div class="md">
<h1>{html.escape(lesson["title"])}</h1>
{body_html}
<div class="pager">{''.join(pager)}</div>
</div></div></div>
{toc_html}
</div></div></div>
</main>'''
    return page(f'{lesson["title"]} - Terraform Workshop', body, root="../")

# ---------------------------------------------------------------- main
def main():
    # Single-flight lock: watch mode can fire several rebuilds at once
    # (editor temp files). The first one builds; the rest exit quietly.
    lock = HERE / ".site-build.lock"
    try:
        fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
    except FileExistsError:
        # stale lock (>60s old) means a crashed build - steal it
        try:
            if time.time() - lock.stat().st_mtime > 60:
                lock.unlink()
                fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            else:
                print("rebuild already running - skipped")
                return
        except FileExistsError:
            print("rebuild already running - skipped")
            return
    else:
        os.close(fd)
    try:
        _build()
    finally:
        try:
            lock.unlink()
        except FileNotFoundError:
            pass

def _build():
    lessons = json.loads((CONTENT / "lessons" / "lessons.json").read_text())
    tasks = json.loads((CONTENT / "tasks" / "tasks.json").read_text())
    chapters = json.loads((HERE / "chapters.json").read_text())
    lessons = sorted(lessons, key=lambda l: l["id"])
    tasks_by_lesson = {}
    for t in tasks:
        tasks_by_lesson.setdefault(t["lesson"], []).append(t)

    # Build into a staging dir and swap atomically: a concurrent rebuild
    # (watch mode) can never see a half-written site, and a failed build
    # never destroys the previous one.
    stage = OUT.parent / ".site-build.tmp"
    if stage.exists():
        shutil.rmtree(stage)
    (stage / "labs").mkdir(parents=True)
    (stage / "assets").mkdir(parents=True)
    if CSS_SRC.exists():
        shutil.copy2(CSS_SRC, stage / "assets" / "codewizard.css")
    else:
        (stage / "assets" / "codewizard.css").write_text("/* codewizard.css missing */")

    (stage / "index.html").write_text(
        build_index(lessons, chapters, tasks_by_lesson), encoding="utf-8")
    ids = [l["id"] for l in lessons]
    for idx, l in enumerate(lessons):
        prev_id = ids[idx - 1] if idx > 0 else None
        next_id = ids[idx + 1] if idx + 1 < len(ids) else None
        html_txt = build_lab(l["id"], l, lessons, chapters, prev_id, next_id)
        (stage / "labs" / f'{l["id"]:02d}-{slugify(l["title"])}.html').write_text(
            html_txt, encoding="utf-8")

    old = OUT.parent / ".site-old.tmp"
    if old.exists():
        shutil.rmtree(old)
    if OUT.exists():
        OUT.rename(old)
    stage.rename(OUT)
    if old.exists():
        shutil.rmtree(old)
    print(f"site built: {len(lessons)} labs + index -> {OUT}")

if __name__ == "__main__":
    main()