<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/wP-dark.png"><img src="../look/family/wP-light.png" alt="Web P-Type: HTTP and the web: parse, respond, publish dP pages" width="100%"></picture>

<p align="center"><a href="xP.md">← Shell</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="nP.md">Network →</a></p>

HTTP/1.1 with no allocation: [`lib/wp.p`](../../lib/wp.p) parses a request line and headers in place
and returns offsets into the buffer, so nothing is copied. It reports a complete request, a need
for more bytes, or a malformed request (answer 400). `wp_status` writes the response head.
Pages come from dP.

```text
k = call wp_parse w r            ; 0 = complete, 1 = more bytes needed, -1 = malformed
m = ld64 r WR_METHOD             ; WP_GET
p = ld64 r WR_PATH               ; where the path starts in the request
n = call wp_status o 200 1234    ; "HTTP/1.1 200", Content-Length: 1234
```

## Use it

```sh
cat lib/wp.p yours.p | bin/pc > yours
```

| | |
|---|---|
| Kind | Library |
| Lives in | [`lib/wp.p`](../../lib/wp.p) |
| Checked by | [`lib_tests.p`](../../examples/family/lib_tests.p) |
