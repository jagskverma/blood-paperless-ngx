set -eu
src=.lab/financebench/data/financebench_open_source.jsonl
jq -r '[.financebench_id,.doc_name,([.evidence[].evidence_page_num+1]|join(",")),(.question|gsub("[\\t\\n\\r]";" "))]|@tsv' "$src" >.lab/questions.tsv
jq -r '.financebench_id as $id|.evidence[]|[$id,.doc_name,(.evidence_page_num+1),(.evidence_text|gsub("[\\t\\n\\r]";" | "))]|@tsv' "$src" >.lab/evidence.tsv
