#!/usr/bin/env python3
"""Resolve the JCM Issuance tab, which the original scrape captured as template.

    python3 resolve-issuance.py            # writes issuance.md per project

The project pages deliver the Issuance tab through inline
`updateContent_FIELD('value','NN')` calls near the end of the document rather
than as table markup. The 2026-08-05 scrape saved the surrounding template, so
every summary.md carries literal placeholders — `notified_amount_credits_japan_01`,
`serial_number_japan_02`, `monitoring_fromdate - monitoring_todate` — and MN005
shows 30 issuance blocks for a project with one monitoring period. Anything read
from those sections is not data.

This parses the calls instead. Fields are keyed by their trailing period index,
so a project's real monitoring-period count falls out of the data rather than
being assumed.
"""
import re, subprocess, sys, os

FIELDS = ['monitoring_fromdate', 'monitoring_todate', 'issued_date',
          'issued_total_amount', 'notified_amount_credits_host',
          'issued_amount_credits_host', 'serial_number_host',
          'date_issuance_host', 'notified_amount_credits_japan',
          'issued_amount_credits_japan', 'serial_number_japan',
          'date_issuance_japan']

CALL = re.compile(r"updateContent_([a-zA-Z_]+)\('((?:[^'\\]|\\.)*)','(\d+)'\)")

for ref in sorted(d for d in os.listdir('.') if re.fullmatch(r'MN\d{3}', d)):
    url = f'https://www.jcm.go.jp/jc/projects/{ref.lower()}/'
    html = subprocess.run(['curl', '-s', url], capture_output=True, text=True).stdout
    periods = {}
    for field, value, idx in CALL.findall(html):
        if field in FIELDS:
            periods.setdefault(idx, {})[field] = value.strip()
    # a period is real only if it carries a monitoring window
    real = {k: v for k, v in sorted(periods.items())
            if v.get('monitoring_fromdate') or v.get('issued_total_amount')}
    lines = [f'# {ref} — Issuance (resolved from updateContent calls)',
             '',
             f'Source: {url}',
             'Resolved by `resolve-issuance.py`. The original scrape captured this',
             'tab as unresolved template placeholders; do not use summary.md for',
             'issuance figures.',
             '',
             f'**Monitoring periods with data: {len(real)}**',
             '']
    for idx, v in real.items():
        lines += [f'## Period {idx}',
                  f"- Monitoring period: {v.get('monitoring_fromdate','?')} – {v.get('monitoring_todate','?')}",
                  f"- Issued date: {v.get('issued_date','-')}",
                  f"- **Issued total: {v.get('issued_total_amount','-')}**",
                  f"- To Mongolia: notified {v.get('notified_amount_credits_host','-')}, issued {v.get('issued_amount_credits_host','-').rstrip(',')}",
                  f"- To Japan: notified {v.get('notified_amount_credits_japan','-')}, issued {v.get('issued_amount_credits_japan','-').rstrip(',')}",
                  f"- Serial (MN): {v.get('serial_number_host','-')}",
                  '']
    open(f'{ref}/issuance.md', 'w').write('\n'.join(lines) + '\n')
    tot = [v.get('issued_total_amount', '-') for v in real.values()]
    print(f"{ref}: {len(real)} period(s), issued totals: {', '.join(tot) or '-'}")
