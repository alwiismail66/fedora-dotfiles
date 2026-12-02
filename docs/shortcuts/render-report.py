from pathlib import Path
import json,csv,html
base=Path(__file__).resolve().parent
data=json.loads((base/'report.json').read_text());rows=data['rows']
cards=''.join('<article><span>'+html.escape(f['level'])+'</span><h3>'+html.escape(f['title'])+'</h3><p>'+html.escape(f['detail'])+'</p></article>' for f in data['findings'])
encoded=json.dumps(rows,ensure_ascii=False).replace('<','\\u003c')
page=(base/'report-template.html').read_text().replace('__REPORT_FINDINGS__',cards).replace('__REPORT_DATA__',encoded)
(base/'report.html').write_text(page)
(base/'report-ui.js').write_text(page.rsplit('<script>',1)[1].split('</script>',1)[0])
with (base/'report.csv').open('w',newline='') as out:
 writer=csv.DictWriter(out,fieldnames=['scope','key','function','status','note','source']);writer.writeheader();writer.writerows(rows)
print('Rendered',len(rows),'entries')
