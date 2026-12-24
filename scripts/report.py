"""Convert private snapshot metadata after a successful inspection. Never connect to AWS."""
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'reports'
report=(root/'pharmaos-inspection.txt').read_text(encoding='utf8')
if '=== Inspection complete ===' not in report: raise ValueError('Incomplete inspection')
data=json.loads((root/'metadata.json').read_text(encoding='utf8'))
sql=['-- Non-deployable structural reference. No data, comments, expressions, owner, routines or ACL.']
relations=['# Visible foreign keys']
tables=['# Catalog tables (not proof of SELECT access)']
for row in data:
    name=row['name']
    tables.append('- `'+name+'`')
    sql.append('CREATE TABLE '+name+' (\n  '+(row['columns'] or '')+'\n);')
for row in data:
    for key in row['constraints'] or []:
        sql.append('ALTER TABLE '+row['name']+' ADD '+key+';')
        if key.startswith('FOREIGN'): relations.append('- `'+row['name']+' '+key+'`')
for name,lines in [('existing-tables.md',tables),('existing-relationships.md',relations),('existing-schema.sql',sql)]:
    (root/name).write_text('\n'.join(lines)+'\n',encoding='utf8')
