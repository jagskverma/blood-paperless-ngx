set -eu
cd .lab
mkdir mixed
cp -c pr/{text,scan}/*.pdf mixed/
cp -cR financebench/pdfs feed-finance
cp -cR mixed feed-s4
shasum -a 256 mixed/*.pdf >../evidence/s4.sha256
