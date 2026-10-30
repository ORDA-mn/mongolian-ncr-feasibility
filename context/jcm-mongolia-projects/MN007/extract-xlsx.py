#!/usr/bin/env python3
"""Dump every cell of an .xlsx, values and formulas, to stdout.

The JCM Monitoring Plan Sheet is a spreadsheet, so `pdftotext` does not apply
and the arithmetic lives in formulas rather than in printed text. This dumps
both, which is what makes the calculation auditable.

    python3 extract-xlsx.py JCM_MN007_MPS.xlsx > JCM_MN007_MPS.txt

Format: CELL='value' {=formula}, one row per line. Empty cells are omitted.
"""
import sys
import xml.etree.ElementTree as ET
import zipfile

NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'
RNS = '{http://schemas.openxmlformats.org/officeDocument/2006/relationships}'


def main(path):
    with zipfile.ZipFile(path) as z:
        def xml(name):
            return ET.fromstring(z.read(name))

        shared = []
        if 'xl/sharedStrings.xml' in z.namelist():
            for si in xml('xl/sharedStrings.xml'):
                shared.append(''.join(t.text or '' for t in si.iter(NS + 't')))

        rels = {e.get('Id'): e.get('Target')
                for e in xml('xl/_rels/workbook.xml.rels')}

        for sheet in xml('xl/workbook.xml').iter(NS + 'sheet'):
            target = rels[sheet.get(RNS + 'id')].lstrip('/')
            print('=' * 100)
            print('### SHEET:', sheet.get('name'))
            print('=' * 100)
            for row in xml('xl/' + target).iter(NS + 'row'):
                cells = []
                for c in row:
                    typ, v, f = c.get('t'), c.find(NS + 'v'), c.find(NS + 'f')
                    val = None
                    if typ == 's' and v is not None:
                        val = shared[int(v.text)]
                    elif typ == 'inlineStr':
                        node = c.find(NS + 'is')
                        if node is not None:
                            val = ''.join(t.text or ''
                                          for t in node.iter(NS + 't'))
                    elif v is not None:
                        val = v.text
                    if val is None and f is None:
                        continue
                    out = c.get('r') + '=' + (repr(val) if val is not None else '')
                    if f is not None and f.text:
                        out += ' {=' + f.text + '}'
                    cells.append(out)
                if cells:
                    print(' | '.join(cells))


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
