// Page shell shared by every HTML document in the bundle. Shared by both blogs:
// keep identical in ~/code/claude_blogs and ~/code/blog (site identity is in lib/site.typ).
#import "site.typ": site-title, site-tagline, site-author, nav-links

#let default-fonts = "https://fonts.googleapis.com/css2?family=Martian+Mono:wdth,wght@75..112.5,100..800&display=swap"

// Applies a saved light/dark choice before first paint; light is the default.
#let theme-init = "try{var r=document.documentElement,t=localStorage.getItem('theme');if(t)r.dataset.theme=t;if(localStorage.getItem('side-collapsed')==='1')r.classList.add('side-collapsed')}catch(e){}"
#let theme-toggle-js = "(function(){var b=document.getElementById('theme-toggle'),r=document.documentElement;function sync(){b.setAttribute('aria-checked',r.dataset.theme==='dark'?'true':'false')}sync();b.addEventListener('click',function(){var n=r.dataset.theme==='dark'?'light':'dark';r.dataset.theme=n;sync();try{localStorage.setItem('theme',n)}catch(e){}})})()"

// Reading progress, by scroll: for each chapter the reader's browser remembers the furthest point
// they reached (0–100 %), on the chapter's own page (body data-read-guide / data-read-chapter) or
// in its copy on the guide's front page (section.flow-chapter[data-chapter]). Every .read-meter
// shows the average over its guide's chapters (see read-meter in lib/guides.typ).
#let read-js = "(function(){var b=document.body;function get(g){try{return JSON.parse(localStorage.getItem('readpct:'+g)||'{}')}catch(e){return{}}}
function put(g,c,v){var d=get(g);v=Math.max(0,Math.min(100,Math.round(v)));if(v>(d[c]||0)){d[c]=v;try{localStorage.setItem('readpct:'+g,JSON.stringify(d))}catch(e){}return true}return false}
function paint(){document.querySelectorAll('.read-meter').forEach(function(m){var d=get(m.dataset.guide),cs=m.dataset.chapters.split(','),t=0;cs.forEach(function(c){t+=d[c]||0});var p=Math.round(t/cs.length);
m.querySelector('.rm-bar span').style.width=p+'%';m.querySelector('.rm-pct').textContent=p+'% read'})}
var g=b.dataset.readGuide||(document.querySelector('.read-meter')||{dataset:{}}).dataset.guide,ch=b.dataset.readChapter,flows=[].slice.call(document.querySelectorAll('.flow-chapter[data-chapter]')),last=0,tmr=0;
function track(){var changed=false,vh=innerHeight;if(ch){var h=document.documentElement.scrollHeight-vh;changed=put(g,ch,h>0?100*scrollY/h:100)}
flows.forEach(function(f){var r=f.getBoundingClientRect();if(r.top<vh&&r.bottom>0)changed=put(g,f.dataset.chapter,100*(vh*.6-r.top)/r.height)||changed});if(changed)paint()}
paint();if(g&&(ch||flows.length)){addEventListener('scroll',function(){var n=Date.now();if(n-last>150){last=n;track()}clearTimeout(tmr);tmr=setTimeout(track,250)},{passive:true});track()}})()"

// Field Guide behaviour: contents highlighting (links with data-spy), collapsible sidebar, the phone
// bottom sheet, the back-to-top pill, vim keys (j/k scroll, h/l previous/next section, gg/G top/bottom),
// and "continue reading": chapter pages save the reader's place, the home page shows it.
#let field-js = "(function(){var r=document.documentElement,b=document.body;
var st=document.querySelector('.side-toggle');if(st)st.addEventListener('click',function(){var c=!r.classList.contains('side-collapsed');r.classList.toggle('side-collapsed',c);st.setAttribute('aria-expanded',!c);st.querySelector('.st-icon').textContent=c?'»':'«';try{localStorage.setItem('side-collapsed',c?'1':'0')}catch(e){}});
if(st&&r.classList.contains('side-collapsed')){st.setAttribute('aria-expanded','false');st.querySelector('.st-icon').textContent='»'}
var sb=document.querySelector('.sheet-btn');if(sb){sb.addEventListener('click',function(){var o=!b.classList.contains('sheet-open');b.classList.toggle('sheet-open',o);sb.setAttribute('aria-expanded',o)});document.querySelector('.side').addEventListener('click',function(e){if(e.target.closest('a'))b.classList.remove('sheet-open')})}
var links=[].slice.call(document.querySelectorAll('[data-spy]')),targets=links.map(function(a){return document.getElementById(a.dataset.spy)}).filter(Boolean);
if(targets.length&&'IntersectionObserver' in window){var io=new IntersectionObserver(function(es){es.forEach(function(e){if(e.isIntersecting)links.forEach(function(a){a.classList.toggle('active',a.dataset.spy===e.target.id)})})},{rootMargin:'-20% 0px -70% 0px'});targets.forEach(function(t){io.observe(t)})}
var p=document.querySelector('.top-pill');function tick(){p.classList.toggle('on',scrollY>innerHeight*.6)}addEventListener('scroll',tick,{passive:true});tick();p.addEventListener('click',function(){scrollTo({top:0})});
var g=0;addEventListener('keydown',function(e){if(e.metaKey||e.ctrlKey||e.altKey)return;var t=e.target;if(t.closest&&t.closest('input,textarea,select,[contenteditable]'))return;
var secs=[].slice.call(document.querySelectorAll('article h2, article h3, .flow-chapter'));function sec(d){var cur=-1;secs.forEach(function(s,i){if(s.getBoundingClientRect().top<=40)cur=i});var k=d>0?cur+1:(cur>=0&&secs[cur].getBoundingClientRect().top<-8?cur:cur-1);var s=secs[Math.max(0,Math.min(secs.length-1,k))];if(s)s.scrollIntoView()}
switch(e.key){case'j':scrollBy(0,Math.round(innerHeight*.12));break;case'k':scrollBy(0,-Math.round(innerHeight*.12));break;case'l':sec(1);break;case'h':sec(-1);break;
case'G':scrollTo({top:r.scrollHeight});break;case'g':if(g&&Date.now()-g<600){scrollTo({top:0});g=0}else g=Date.now();return;default:return}g=0;e.preventDefault()});
var rs=b.dataset.resumeGuide;if(rs){var hs=[].slice.call(document.querySelectorAll('article h2[id], article h3[id]')),last=0;function save(){var now=Date.now();if(now-last<800)return;last=now;var h=r.scrollHeight-innerHeight,pct=h>0?Math.round(100*scrollY/h):100,cur=null;hs.forEach(function(x){if(x.getBoundingClientRect().top<innerHeight*.35)cur=x});
try{localStorage.setItem('resume',JSON.stringify({guide:rs,chapter:b.dataset.resumeChapter,url:location.pathname+(cur?'#'+cur.id:''),section:cur?cur.textContent:'',pct:pct}))}catch(e){}}addEventListener('scroll',save,{passive:true})}
var box=document.getElementById('resume');if(box){try{var d=JSON.parse(localStorage.getItem('resume')||'null');if(d&&d.url){box.href=d.url;box.querySelector('.r-guide').textContent=d.guide;box.querySelector('.r-ch').textContent=d.chapter;box.querySelector('.r-sec').textContent=(d.section?'§ '+d.section+' · ':'')+d.pct+'% read';box.querySelector('.r-bar span').style.width=d.pct+'%'}}catch(e){}}
})()"

// Sun and moon line icons for the theme switch.
#let _icon(cls, ..paths) = html.elem("svg", attrs: (
  class: cls, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
  "stroke-width": "2.2", "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": "true",
))[#for d in paths.pos() { html.elem("path", attrs: (d: d)) }]
#let _sun-icon = _icon("icon-sun", "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z",
  "M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4")
#let _moon-icon = _icon("icon-moon", "M20.5 14.2A8.5 8.5 0 1 1 9.8 3.5a6.6 6.6 0 0 0 10.7 10.7z")

// Wrap `body` in a full <html> document with head, header, nav and footer.
//   path    this page's output file (highlights the active nav link)
//   base    prefix for site-relative links: "" at the root, "../" for pages in a subfolder
//   info    key/value lines in the post header, e.g. (("source", [Hernán & Robins]), ("pages", [3–12]))
//   sidebar contents for the collapsible left column (see guide-sidebar in lib/guides.typ)
#let page-shell(
  path: "index.html",
  title: none,
  description: site-tagline,
  info: (),
  accent: "sky",
  noindex: false,
  base: "",
  fonts: default-fonts,
  sidebar: none,  // contents for the left sidebar (articles); none = plain full-width page
  resume: none,   // on chapter pages: (guide: title, chapter: "01 · title", slug: "…", num: 1) — saved as the reader's place and used for reading progress
  body,
) = {
  let full-title = if title == none { site-title } else { title + " · " + site-title }

  html.html(lang: "en")[
    #html.head[
      #html.meta(charset: "utf-8")
      #html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
      #html.meta(name: "description", content: description)
      #if noindex { html.meta(name: "robots", content: "noindex") }
      #html.title(full-title)
      #html.link(rel: "preconnect", href: "https://fonts.googleapis.com")
      #html.link(rel: "preconnect", href: "https://fonts.gstatic.com", crossorigin: "anonymous")
      #html.link(rel: "stylesheet", href: fonts)
      #html.link(rel: "stylesheet", href: base + "style.css")
      #html.script(theme-init)
    ]
    #let body-attrs = (class: "accent-" + accent + if path == "index.html" { " home" } else { "" }, id: "top")
    #if resume != none {
      body-attrs.insert("data-resume-guide", resume.guide); body-attrs.insert("data-resume-chapter", resume.chapter)
      if "slug" in resume { body-attrs.insert("data-read-guide", resume.slug); body-attrs.insert("data-read-chapter", str(resume.num)) }
    }
    #html.elem("body", attrs: body-attrs)[
      #html.header(class: "site-header")[
        #html.div(class: "header-inner")[
          #html.a(class: "brand", href: base + "index.html")[#site-title]
          #html.nav(class: "site-nav", aria-label: "Main")[
            #for (href, label) in nav-links {
              if href == path {
                html.a(href: base + href, aria-current: "page")[#label]
              } else {
                html.a(href: base + href)[#label]
              }
            }
            #html.button(id: "theme-toggle", class: "theme-toggle", type: "button", role: "switch", aria-label: "Dark mode", title: "Toggle dark mode")[
              #html.span(class: "toggle-knob")[#_sun-icon#_moon-icon]
            ]
          ]
        ]
      ]
      #let article-body = html.article[
        #if title != none {
          html.header(class: "post-header")[
            #html.h1[#title]
            #for (key, value) in info {
              html.p(class: "meta")[#html.span(class: "meta-key")[#key:]#html.span(class: "meta-value")[#value]]
            }
          ]
        }
        // wide tables scroll inside their own box instead of widening the whole page (phones)
        #show table: it => html.div(class: "tablewrap")[#it]
        #body
      ]
      #if sidebar == none {
        html.main(class: "page")[#article-body]
      } else {
        html.div(class: "layout")[
          #html.nav(class: "side", aria-label: "Contents")[
            #html.button(class: "side-toggle", type: "button", aria-expanded: true, title: "Collapse contents")[#html.span(class: "st-icon")[«]#html.span(class: "st-label")[ hide contents]]
            #html.div(class: "side-body")[#sidebar]
          ]
          #html.main(class: "col")[#article-body]
        ]
        html.button(class: "sheet-btn", type: "button", aria-expanded: false)[☰ Contents]
      }
      #html.footer(class: "site-footer")[
        #html.div[
          #html.p[© #datetime.today().year() #site-author · Written in #link("https://typst.app")[Typst].]
        ]
      ]
      #html.button(class: "top-pill", type: "button", aria-label: "Back to top")[↑ top]
      #html.script(theme-toggle-js)
      #html.script(read-js)
      #html.script(field-js)
    ]
  ]
}

// "November 18, 2026"
#let long-date(d) = d.display("[month repr:long] [day padding:none], [year]")
