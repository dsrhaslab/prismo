// Diagramas dos slides, construídos progressivamente: cada função recebe o passo corrente e
// desenha apenas o que já foi apresentado. Um retângulo invisível fixa a área do desenho,
// para que este não mude de tamanho nem de posição entre passos.

#import "@preview/cetz:0.4.1"
#import "theme.typ": palette

#let arrow = (end: "stealth", fill: black, scale: 1.0)

#let node(name, pos, w, h, body, fill: white, stroke: 1pt + black, radius: 0.12) = {
  import cetz.draw: rect, content
  let (x, y) = pos
  rect((x - w / 2, y - h / 2), (x + w / 2, y + h / 2), fill: fill, stroke: stroke, radius: radius, name: name)
  content(pos, align(center, body))
}

#let small(body) = text(size: 0.78em, fill: luma(80), body)

// Fila concorrente com três posições, preenchidas ou livres.
#let channel(name, pos, filled, cell: 0.8) = {
  import cetz.draw: rect
  let (x, y) = pos
  let width = 3 * cell + 0.2
  rect((x - width / 2, y - 0.3), (x + width / 2, y + 0.3), radius: 0.12, name: name)
  for i in range(3) {
    let x0 = x - width / 2 + 0.1 + i * cell
    rect(
      (x0, y - 0.18),
      (x0 + cell, y + 0.18),
      fill: if filled { palette.unique-fill } else { luma(245) },
      stroke: 0.7pt + if filled { palette.unique-stroke } else { luma(110) },
    )
  }
}

#let region(from, to, label) = {
  import cetz.draw: rect, content
  rect(from, to, radius: 0.2, stroke: (paint: luma(120), dash: "dashed", thickness: 0.9pt))
  content((from.at(0) + 0.2, to.at(1) - 0.12), anchor: "north-west", text(fill: luma(90), emph(label)))
}

#let tag(pos, body) = {
  import cetz.draw: content
  content(pos, body, frame: "rect", fill: white, stroke: none, padding: 0.08)
}

// ---------------------------------------------------------------------------
// Motivação
// ---------------------------------------------------------------------------

// Passo 1: em produção, as aplicações escrevem no sistema de armazenamento. Passo 2: em
// teste, um benchmark toma o lugar das aplicações, sobre o mesmo sistema. Passo 3: as duas
// perguntas, se a carga se parece com a real e se o valor medido corresponde ao real.
#let motivation(s) = {
  set text(size: 14pt)
  set par(leading: 0.4em)
  cetz.canvas(length: 1cm, {
    import cetz.draw: *
    set-style(stroke: 1pt)
    rect((0, -0.5), (25.6, 7.1), stroke: none)

    let (prod, test, mid) = (5.6, 1.0, 3.3)
    let (src, sys, out) = (3.4, 12.8, 22.2)
    let (bw, bh, sw) = (6.6, 2.0, 7.2)

    // sistema de armazenamento, o mesmo nas duas situações
    node("sys", (sys, mid), sw, 7.4, none, fill: luma(245))
    content((sys, 6.65), anchor: "north", strong[Sistema de armazenamento])
    for (i, body) in ([deduplicação], [compressão], [interface de E/S]).enumerate() {
      node(none, (sys, 5.05 - i * 1.05), 5.0, 0.8, body, fill: white, stroke: 0.8pt + luma(110), radius: 0.1)
    }
    line((sys, 2.55), (sys, 1.05), mark: arrow, stroke: 0.8pt + luma(90))
    node(none, (sys, 0.55), 5.0, 0.8, [dispositivo NVMe], fill: palette.system-fill, stroke: 0.8pt + luma(110), radius: 0.1)

    let row(y, source, result) = {
      node(none, (src, y), bw, bh, source, fill: palette.unique-fill, stroke: 1pt + palette.unique-stroke)
      line((src + bw / 2, y), (sys - sw / 2, y), mark: arrow)
      line((sys + sw / 2, y), (out - bw / 2, y), mark: arrow)
      node(none, (out, y), bw, bh, result, fill: palette.dup-fill, stroke: 1pt + palette.dup-stroke)
    }

    row(prod, [*Aplicações em produção* \ #small[IA, análise de dados, serviços]], [*Desempenho real* \ #small[débito, latência, espaço]])
    if s >= 2 {
      row(test, [*_Benchmark_ em teste* \ #small[carga sintética]], [*Desempenho medido* \ #small[débito, latência, espaço]])
    }
    if s >= 3 {
      content((src, mid), text(size: 24pt, weight: "bold", fill: palette.mark)[≈ ?])
      content((out, mid), text(size: 24pt, weight: "bold", fill: palette.mark)[\= ?])
    }
  })
}

// Bloco de uma sequência escrita: verde se for a primeira ocorrência, azul se for cópia.
#let seq-cell(letter, dup, size: 0.62cm) = box(
  width: size,
  height: size,
  radius: 2pt,
  fill: if dup { palette.dup-fill } else { palette.unique-fill },
  stroke: 0.8pt + if dup { palette.dup-stroke } else { palette.unique-stroke },
  align(center + horizon, text(size: 12pt, weight: "bold", letter)),
)

#let seq-row(letters) = {
  let cells = ()
  for (i, l) in letters.enumerate() {
    cells.push(seq-cell(l, letters.slice(0, i).contains(l)))
  }
  stack(dir: ltr, spacing: 0.09cm, ..cells)
}

// Bloco comprimido: contorno tracejado do tamanho original e parte que resta gravar.
#let squeezed(kept, size: 0.62cm) = box(
  width: size,
  height: size,
  stroke: (paint: luma(120), dash: "dashed", thickness: 0.7pt),
  place(left, box(width: kept * 1%, height: 100%, fill: palette.unique-fill, stroke: 0.8pt + palette.unique-stroke)),
)

// Sequências de blocos, cada uma com uma legenda por cima.
#let captioned-rows(..rows) = stack(
  spacing: 0.22cm,
  ..rows.pos().map(((caption, body)) => stack(spacing: 0.12cm, text(size: 11.5pt, fill: luma(70), caption), body)),
)

// Lacuna 1: o benchmark repete sempre o mesmo bloco, em produção as cópias variam.
#let content-gap() = captioned-rows(
  ([_Benchmark_: sempre o bloco A], seq-row(("A", "B", "A", "A", "C", "A", "A", "D"))),
  ([Produção: cópias de vários blocos], seq-row(("A", "B", "C", "A", "D", "B", "E", "C"))),
)

// Resposta 1: cópias de vários blocos, e cada bloco com a sua compressibilidade.
#let content-answer() = captioned-rows(
  ([Duplicados de vários blocos], seq-row(("A", "B", "C", "A", "D", "B", "E", "C"))),
  ([Compressibilidade própria], stack(dir: ltr, spacing: 0.09cm, ..(100, 45, 70, 25, 100, 60, 35, 85).map(squeezed))),
)

// Suporte das ferramentas (colunas) às quatro interfaces (linhas). Cada coluna é uma cadeia
// com um carácter por interface: "y" sim, "p" parcial, "n" não.
#let support-matrix(..tools, widths: auto) = {
  let names = tools.pos().map(t => t.at(0))
  let values = tools.pos().map(t => t.at(1).clusters())
  let cell(v) = box(
    width: 100%,
    height: 0.4cm,
    radius: 3pt,
    fill: if v == "y" { palette.yes } else if v == "p" { palette.partial } else { palette.no },
    align(center + horizon, text(size: 10.5pt, weight: "bold", if v == "y" [✓] else if v == "p" [_plugin_] else [✗])),
  )
  grid(
    columns: (auto,) + if widths == auto { (1fr,) * names.len() } else { widths },
    column-gutter: 0.1cm,
    row-gutter: 0.07cm,
    align: (right + horizon, center + horizon),
    [], ..names.map(t => text(size: 10pt, t)),
    ..([POSIX], [libaio], [io_uring], [SPDK]).enumerate().map(((i, name)) => (
      text(size: 11pt, name),
      ..values.map(v => cell(v.at(i))),
    )).flatten(),
  )
}

// Fração do volume de uma carga da campanha (752.91 GiB) que cada trace cobre; com
// `extended`, a extensão sintética completa o resto.
#let trace-coverage(..rows, extended: false) = grid(
  columns: (auto, 1fr, auto),
  column-gutter: 0.2cm,
  row-gutter: 0.22cm,
  align: (right + horizon, left + horizon, left + horizon),
  ..rows.pos().map(((name, share)) => (
    text(size: 12pt, name),
    box(width: 100%, height: 0.42cm, fill: if extended { palette.callout } else { white }, stroke: 0.8pt + luma(140), radius: 2pt,
      place(left, box(width: share * 1%, height: 100%, fill: luma(130), radius: (left: 2pt)))),
    text(size: 11pt, if extended [100%] else [#share%]),
  )).flatten(),
)

// ---------------------------------------------------------------------------
// Deduplicação e compressão
// ---------------------------------------------------------------------------

// Passo 1: sem otimizações, cada bloco lógico é escrito. Passo 2: os duplicados passam a
// apontadores. Passo 3: cada bloco único é comprimido.
#let dedup-intro(s) = {
  set text(size: 14pt)
  cetz.canvas(length: 1.2cm, {
    import cetz.draw: *
    rect((-4.4, -1.75), (13.8, 4.3), stroke: none)

    let logical = ("A", "B", "C", "A", "D", "B")
    let gap = 1.45
    let bw = 1.1
    let bh = 0.85
    let top = 3.3
    let bottom = 0.2

    content((-0.75, top), anchor: "east", align(right)[Visão lógica \ #small[escrita pela aplicação]])
    content((-0.75, bottom), anchor: "east", align(right)[Visão física \ #small[gravada no dispositivo]])

    // posição física de cada bloco, consoante os duplicados sejam ou não eliminados
    let unique = ("A", "B", "C", "D")
    let physical = if s == 1 { logical } else { unique }
    let reduction = (A: 0.5, B: 0.0, C: 0.3, D: 0.75)

    for (i, b) in logical.enumerate() {
      let duplicate = s >= 2 and logical.slice(0, i).contains(b)
      node(
        "l" + str(i),
        (i * gap, top),
        bw,
        bh,
        strong(b),
        fill: if duplicate { palette.dup-fill } else { palette.unique-fill },
        stroke: 1pt + if duplicate { palette.dup-stroke } else { palette.unique-stroke },
      )
    }

    for (j, b) in physical.enumerate() {
      let x = j * gap
      if s >= 3 {
        // contorno tracejado do bloco original e parte preenchida após a compressão
        let w = bw * (1 - reduction.at(b))
        rect(
          (x - bw / 2, bottom - bh / 2),
          (x + bw / 2, bottom + bh / 2),
          stroke: (paint: luma(120), dash: "dashed", thickness: 0.8pt),
        )
        rect(
          (x - bw / 2, bottom - bh / 2),
          (x - bw / 2 + w, bottom + bh / 2),
          fill: palette.unique-fill,
          stroke: 1pt + palette.unique-stroke,
        )
        content((x, bottom), strong(b))
        content(
          (x, bottom - bh / 2 - 0.32),
          text(size: 11pt, fill: luma(70), if reduction.at(b) == 0 { [0%] } else [−#{ int(reduction.at(b) * 100) }%]),
        )
      } else {
        node(
          "p" + str(j),
          (x, bottom),
          bw,
          bh,
          strong(b),
          fill: palette.unique-fill,
          stroke: 1pt + palette.unique-stroke,
        )
      }
    }

    // ligações entre a visão lógica e a física
    for (i, b) in logical.enumerate() {
      let j = physical.position(p => p == b)
      let first = not logical.slice(0, i).contains(b)
      if s == 1 { j = i }
      let from = (i * gap, top - bh / 2)
      let to = (j * gap, bottom + bh / 2 + 0.05)
      if s == 1 or first {
        line(from, to, mark: arrow, stroke: 1pt)
      } else {
        line(from, to, mark: arrow, stroke: (paint: palette.dup-stroke, dash: "dashed", thickness: 1.3pt))
      }
    }

    // índice que associa cada bloco à sua posição física
    if s >= 2 {
      let x0 = 9.2
      let w = 2.1
      let rows = (("A", "0"), ("B", "1"), ("C", "2"), ("D", "3"))
      content((x0 + w, 4.05), strong[Índice])
      rect((x0, -0.55), (x0 + 2 * w, 3.75), stroke: 1pt)
      line((x0, 3.1), (x0 + 2 * w, 3.1), stroke: 1pt)
      line((x0 + w, -0.55), (x0 + w, 3.75), stroke: 0.6pt)
      content((x0 + w / 2, 3.42), text(size: 12pt, weight: "bold")[Bloco])
      content((x0 + 1.5 * w, 3.42), text(size: 12pt, weight: "bold")[Posição])
      for (k, (b, p)) in rows.enumerate() {
        let y = 2.7 - k * 0.85
        content((x0 + w / 2, y), b)
        content((x0 + 1.5 * w, y), p)
      }
    }

    // legenda
    let ly = -1.55
    rect((-4.2, ly - 0.15), (-3.85, ly + 0.15), fill: palette.unique-fill, stroke: 0.8pt + palette.unique-stroke)
    content((-3.7, ly), anchor: "west", text(size: 11pt)[bloco único])
    if s >= 2 {
      rect((-1.2, ly - 0.15), (-0.85, ly + 0.15), fill: palette.dup-fill, stroke: 0.8pt + palette.dup-stroke)
      content((-0.7, ly), anchor: "west", text(size: 11pt)[bloco duplicado])
      line((2.9, ly), (3.7, ly), mark: arrow)
      content((3.85, ly), anchor: "west", text(size: 11pt)[escrita])
      line((5.6, ly), (6.4, ly), mark: arrow, stroke: (paint: palette.dup-stroke, dash: "dashed", thickness: 1.3pt))
      content((6.55, ly), anchor: "west", text(size: 11pt)[apontador])
    }
  })
}

// ---------------------------------------------------------------------------
// Arquitetura do Prismo
// ---------------------------------------------------------------------------

// `focus` destaca a vermelho os geradores em discussão: "gen" os três, "cnt" só o de conteúdo.
#let architecture(s, focus: none) = {
  set text(size: 13pt)
  set par(leading: 0.4em)
  cetz.canvas(length: 0.95cm, {
    import cetz.draw: *
    set-style(stroke: 1pt)
    rect((-0.4, -0.65), (26.1, 8.75), stroke: none)

    // configuração, a partir da qual os geradores e o motor são instanciados
    node("user", (1.95, 8.15), 3.2, 0.95, [Utilizador])
    node("config", (10.2, 8.15), 8.6, 0.95, [Configuração da carga (JSON)], fill: palette.dup-fill, stroke: 1pt + palette.dup-stroke)
    line("user.east", "config.west", mark: arrow)
    tag((4.7, 8.15), small[descreve])
    line("config.south", (10.2, 7.1))
    line((1.95, 7.1), (18.75, 7.1))
    line((1.95, 7.1), (1.95, 6.25), mark: arrow)
    line((18.75, 7.1), (18.75, 6.25), mark: arrow)
    content((2.2, 6.68), anchor: "west", small[instancia os geradores])
    content((18.5, 6.68), anchor: "east", small[instancia o motor])

    region((-0.3, -0.55), (8.35, 6.2), [Geração])
    region((12.15, -0.55), (21.15, 6.2), [Submissão])

    // geradores, um por dimensão do pedido
    for (name, title, y) in (("acc", [Acessos], 4.55), ("ops", [Operações], 2.7), ("cnt", [Conteúdo], 0.85)) {
      node(name, (1.95, y), 3.7, 1.5, [*#title* \ #small[sintético ou _trace_]])
    }
    if focus != none {
      let top = if focus == "cnt" { 1.75 } else { 5.45 }
      rect((-0.05, -0.05), (3.95, top), radius: 0.15, stroke: 2pt + palette.mark)
    }

    if s >= 2 {
      for y in (4.55, 2.7, 0.85) { line((3.8, y), (4.35, y)) }
      line((4.35, 4.55), (4.35, 0.85))
      line((4.35, 2.7), (4.95, 2.7), mark: arrow)
      node("prod", (6.5, 2.7), 3.1, 1.6, [*Produtor*])
      channel("req", (10.25, 3.35), true)
      content((10.25, 3.85), anchor: "south", small[pedidos preenchidos])
      line((8.05, 3.35), "req.west", mark: arrow)
    }

    // motor de E/S
    node("iface", (18.75, 2.8), 3.5, 5.1, none)
    content((18.75, 5.05), anchor: "north", align(center)[*Interface* \ *de E/S*])
    for (i, engine) in ([POSIX], [libaio], [io_uring], [SPDK]).enumerate() {
      node(none, (18.75, 3.45 - i * 0.85), 2.8, 0.65, text(size: 12pt, engine), fill: luma(245), stroke: 0.8pt + luma(110), radius: 0.1)
    }

    if s >= 3 {
      line("req.east", (12.5, 3.35), mark: arrow)
      node("cons", (14.25, 2.7), 3.5, 1.6, [*Consumidor*])
      line((16.0, 2.7), (17.0, 2.7), mark: arrow)
      node("dev", (24.1, 2.7), 3.8, 1.6, [*Dispositivo*], fill: palette.system-fill)
      line((20.5, 2.7), (22.2, 2.7), mark: arrow)
    }

    if s >= 4 {
      channel("free", (10.25, 2.05), false)
      content((10.25, 1.55), anchor: "north", small[estruturas livres])
      line((12.5, 2.05), "free.east", mark: arrow)
      line("free.west", (8.05, 2.05), mark: arrow)
    }

    // relatório com as métricas recolhidas pelo consumidor
    if s >= 5 {
      line((14.25, 1.9), (14.25, 1.0), mark: arrow)
      node("report", (14.25, 0.5), 3.5, 0.95, [Relatório], fill: palette.dup-fill, stroke: 1pt + palette.dup-stroke)
    }
  })
}

// ---------------------------------------------------------------------------
// Elementos sem CeTZ
// ---------------------------------------------------------------------------

// Cor de um segmento consoante a redução que a compressão alcança nos seus blocos.
#let shade(r) = gradient.linear(rgb("#edf3fa"), palette.prismo).sample(r * 1%)

// Barra repartida pelos segmentos `(percentagem de blocos, redução)` de um grupo de cópias,
// com a percentagem por cima e a redução por baixo, para caber nos segmentos estreitos.
#let distribution-bar(segments, width: 100%, height: 1.15cm, size: 12pt) = box(
  width: width,
  height: height,
  stroke: 0.8pt + luma(90),
  grid(
    columns: segments.map(((p, r)) => p * 1fr),
    rows: height,
    ..segments.map(((p, r)) => grid.cell(
      fill: shade(r),
      stroke: (right: 0.8pt + luma(90)),
      align(center + horizon, text(size: size, fill: if r >= 40 { white } else { black }, {
        set par(leading: 0.3em)
        [*#p%* \ #if r == 0 [0%] else [−#r%]]
      })),
    )),
  ),
)

// Percurso de um pedido em cada interface de E/S, da aplicação ao disco. Todas as variantes
// partilham o mesmo referencial, para que a fronteira entre o espaço de utilizador e o kernel,
// o kernel e o disco fiquem à mesma altura nos quatro cartões. A seta contínua é o pedido e a
// tracejada a conclusão.
#let io-boundary = (paint: palette.mark, dash: "dashed", thickness: 0.9pt)
#let io-back = (paint: luma(90), dash: "dashed", thickness: 0.9pt)

#let io-path(kind) = {
  set text(size: 12.5pt)
  show raw: set text(size: 10.5pt)
  cetz.canvas(length: 1.04cm, {
    import cetz.draw: *
    let w = 5.2
    let down = 0.75
    let up = 4.45
    let boundary = 5.0
    rect((0, 0.25), (w, 7.05), stroke: none)

    let note(pos, body, anchor: "west") = content(pos, anchor: anchor, text(size: 10pt, fill: luma(50), body))

    line((0, boundary), (w, boundary), stroke: io-boundary)
    node(none, (w / 2, 0.8), 4.6, 0.8, [Disco NVMe], fill: palette.system-fill)

    if kind == "spdk" {
      // a aplicação ligada ao SPDK, que inclui o driver NVMe em espaço de utilizador
      rect((0.3, 5.4), (4.9, 6.2), radius: 0.12, fill: palette.unique-fill, stroke: none)
      rect((0.3, 5.8), (4.9, 6.2), fill: palette.unique-fill, stroke: none)
      line((0.3, 6.2), (4.9, 6.2), stroke: 0.8pt + luma(110))
      rect((0.3, 5.4), (4.9, 7.0), radius: 0.12, stroke: 1pt)
      content((w / 2, 6.6), [Aplicação])
      content((w / 2, 5.8), text(size: 11pt)[SPDK · _driver_ NVMe])

      // kernel contornado
      rect((0.3, 2.9), (3.3, 3.9), radius: 0.12, stroke: (paint: luma(160), dash: "dashed", thickness: 0.9pt))
      content((1.8, 3.6), text(fill: luma(150))[_Kernel_])
      content((1.8, 3.15), text(size: 10pt, fill: luma(150))[contornado])

      line((3.75, 5.4), (3.75, 1.2), mark: arrow, stroke: 1pt)
      line((up, 1.2), (up, 5.4), mark: arrow, stroke: io-back)
      note((3.6, 2.05), [_polling_], anchor: "east")
    } else {
      node(none, (w / 2, 6.6), 4.6, 0.8, [Aplicação])
      rect((0.3, 2.9), (4.9, 3.9), radius: 0.12, fill: palette.system-fill, stroke: 1pt)
      content((w / 2, 3.6), [_Kernel_])
      content((w / 2, 3.15), text(size: 10pt, fill: luma(60), if kind == "uring" [`SQPOLL` consulta a SQ] else [VFS · blocos · _driver_]))

      // kernel e disco, com a conclusão assinalada por interrupção
      line((down, 2.9), (down, 1.2), mark: arrow, stroke: 1pt)
      line((up, 1.2), (up, 2.9), mark: arrow, stroke: io-back)
      note((up - 0.15, 2.05), [interrupção], anchor: "east")

      if kind == "uring" {
        // anéis em memória partilhada, sobre a fronteira
        node(none, (down, boundary), 1.2, 0.6, text(size: 11pt)[SQ], fill: palette.unique-fill, stroke: 0.8pt + palette.unique-stroke, radius: 0.08)
        node(none, (up, boundary), 1.2, 0.6, text(size: 11pt)[CQ], fill: palette.unique-fill, stroke: 0.8pt + palette.unique-stroke, radius: 0.08)
        content((w / 2, boundary), frame: "rect", fill: white, stroke: none, padding: 0.06, align(center, text(size: 9.5pt, fill: luma(50))[memória \ partilhada]))
        line((down, 6.2), (down, 5.3), mark: arrow, stroke: 1pt)
        line((down, 4.7), (down, 3.9), mark: arrow, stroke: 1pt)
        line((up, 3.9), (up, 4.7), mark: arrow, stroke: io-back)
        line((up, 5.3), (up, 6.2), mark: arrow, stroke: io-back)
        note((down + 0.15, 5.75), [SQE])
        note((up - 0.15, 5.75), [CQE], anchor: "east")
      } else {
        line((down, 6.2), (down, 3.9), mark: arrow, stroke: 1pt)
        line((up, 3.9), (up, 6.2), mark: arrow, stroke: io-back)
        if kind == "posix" {
          note((down + 0.15, 5.6), raw("pwrite()"))
          note((up - 0.15, 4.45), [retorno], anchor: "east")
        } else {
          note((down + 0.15, 5.6), raw("io_submit()"))
          note((up - 0.15, 4.45), raw("io_getevents()"), anchor: "east")
        }
      }
    }
  })
}

// Legenda comum aos quatro percursos.
#let io-legend() = {
  // nomes que o import do CeTZ não sobrepõe dentro do canvas (`mark` e `stroke` são funções dele)
  let sample(pen, tip: none) = box(baseline: -0.25em, cetz.canvas(length: 1cm, {
    import cetz.draw: *
    line((0, 0), (1.0, 0), stroke: pen, mark: tip)
  }))
  set text(size: 13pt)
  stack(
    dir: ltr,
    spacing: 0.9cm,
    [#sample(io-boundary) #h(4pt) fronteira utilizador/_kernel_],
    [#sample(1pt + black, tip: arrow) #h(4pt) pedido],
    [#sample(io-back, tip: arrow) #h(4pt) conclusão],
  )
}

// ---------------------------------------------------------------------------
// Extensão de traces
// ---------------------------------------------------------------------------

// Cores dos registos A–F de um trace, e fundos das fases de reprodução e de extensão.
#let record-colors = (
  A: rgb("#c6dbef"), B: rgb("#fdd0a2"), C: rgb("#c7e9c0"),
  D: rgb("#dadaeb"), E: rgb("#fcbba1"), F: rgb("#f3e3a0"),
)
#let replay-fill = luma(236)
#let extension-fill = rgb("#e3eefa")
#let cut-stroke = (paint: black, dash: "dashed", thickness: 1.2pt)

// Registos distribuídos uniformemente entre x0 e x1; "?" desenha uma posição ainda por gerar.
#let record-cells(records, x0, x1, y, cell, height, size) = {
  import cetz.draw: rect, content
  let n = records.len()
  let gap = (x1 - x0 - n * cell) / (n + 1)
  for (i, r) in records.enumerate() {
    let x = x0 + gap + i * (cell + gap)
    if r == "?" {
      rect((x, y - height / 2), (x + cell, y + height / 2), radius: 0.06, stroke: (paint: luma(130), dash: "dashed", thickness: 0.8pt))
      content((x + cell / 2, y), text(size: size, fill: luma(120))[?])
    } else {
      rect((x, y - height / 2), (x + cell, y + height / 2), radius: 0.06, fill: record-colors.at(r), stroke: 0.7pt + luma(110))
      content((x + cell / 2, y), text(size: size, weight: "bold", r))
    }
  }
}

// Faixa do topo: o ficheiro de trace e as posições que a extensão terá de gerar.
#let extension-strip() = {
  set text(size: 14pt)
  cetz.canvas(length: 1cm, {
    import cetz.draw: *
    let w = 25.6
    let cut = w / 2
    rect((0, 0), (cut, 1.3), fill: replay-fill, stroke: none, radius: (west: 0.15))
    rect((cut, 0), (w, 1.3), fill: extension-fill, stroke: none, radius: (east: 0.15))
    record-cells(("A", "B", "C", "D", "E", "F"), 0, cut, 0.65, 1.5, 0.8, 15pt)
    record-cells(("?",) * 6, cut, w, 0.65, 1.5, 0.8, 15pt)
    line((cut, -0.15), (cut, 1.45), stroke: cut-stroke)
    content((cut / 2, -0.45), text(fill: luma(60))[reprodução do ficheiro])
    content((cut + cut / 2, -0.45), text(fill: luma(60))[extensão: o que gerar a seguir? #sym.arrow.r])
    content((cut, 1.75), text(size: 12pt, fill: luma(60))[fim do ficheiro])
  })
}

// Miniatura de cada estratégia, com o mesmo corte entre reprodução e extensão.
#let extension-mini(kind, length: 1cm) = cetz.canvas(length: length, {
  import cetz.draw: *
  let w = 7.2
  let h = 1.7
  let cut = w / 2
  rect((0, 0), (cut, h), fill: replay-fill, stroke: none)
  rect((cut, 0), (w, h), fill: extension-fill, stroke: none)

  if kind == "regression" {
    // registos observados e a reta ajustada, prolongada para lá do fim do ficheiro
    let fit(x) = 1.42 - 0.13 * x
    let observed = ((0.35, 1.52), (0.85, 1.12), (1.35, 1.33), (1.85, 0.98), (2.35, 1.18), (2.85, 0.9))
    line((0.15, fit(0.15)), (cut, fit(cut)), stroke: 1.2pt + palette.prismo)
    line((cut, fit(cut)), (w - 0.1, fit(w - 0.1)), stroke: (paint: palette.accent, dash: "dashed", thickness: 1.4pt))
    for (x, y) in observed {
      circle((x, y), radius: 0.09, fill: palette.prismo, stroke: none)
    }
    for i in range(7) {
      let x = cut + 0.35 + i * 0.5
      circle((x, fit(x)), radius: 0.09, fill: white, stroke: 1pt + palette.accent)
    }
  } else {
    let replay = ("A", "B", "C", "D", "E", "F")
    let next = if kind == "repeat" { replay } else { ("C", "A", "F", "A", "D", "B") }
    // as letras acompanham a escala da miniatura
    record-cells(replay, 0, cut, h / 2, 0.48, 0.8, 10pt * (length / 1cm))
    record-cells(next, cut, w, h / 2, 0.48, 0.8, 10pt * (length / 1cm))
  }
  line((cut, -0.1), (cut, h + 0.1), stroke: cut-stroke)
})

// ---------------------------------------------------------------------------
// Porque falha a extensão por regressão
// ---------------------------------------------------------------------------

#let regression-red = rgb("#c0262d")

// 1. O offset é extrapolado linearmente a partir do último registo, com o passo médio.
#let why-offset() = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let w = 6.6
  let h = 2.6
  let cut = 2.8
  rect((0, 0), (cut, h), fill: replay-fill, stroke: none)
  rect((cut, 0), (w, h), fill: extension-fill, stroke: none)
  let observed = ((0.25, 1.9), (0.55, 0.6), (0.85, 2.2), (1.15, 1.3), (1.45, 2.0), (1.75, 0.8), (2.05, 1.7), (2.35, 2.35), (2.6, 2.1))
  for (x, y) in observed { circle((x, y), radius: 0.07, fill: luma(90), stroke: none) }
  let line-y(x) = 2.1 - (x - cut) * (1.75 / (w - 0.15 - cut))
  line((cut, line-y(cut)), (w - 0.15, line-y(w - 0.15)), stroke: 1.4pt + regression-red)
  for i in range(6) {
    let x = cut + 0.35 + i * 0.6
    circle((x, line-y(x)), radius: 0.08, fill: white, stroke: 1pt + regression-red)
  }
  line((cut, -0.08), (cut, h + 0.08), stroke: cut-stroke)
  content((cut + 0.15, h - 0.08), anchor: "north-west", text(size: 10pt, fill: luma(50))[357 GiB])
  content((w - 0.1, h - 0.08), anchor: "north-east", align(right, text(size: 10pt, fill: luma(50))[−775.8 KiB \ por pedido]))
})

// 2. O identificador de bloco resulta de um hash: uma nuvem sem relação linear com o offset,
// à qual o ajuste por mínimos quadrados responde com uma reta quase plana.
#let why-hash() = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let w = 6.6
  let h = 2.6
  rect((0, 0), (w, h), fill: replay-fill, stroke: none)
  let cloud = (
    (0.3, 1.75), (0.6, 0.5), (0.9, 1.6), (1.2, 0.3), (1.5, 2.3), (1.8, 1.0), (2.1, 1.9),
    (2.4, 0.7), (2.7, 2.1), (3.0, 1.3), (3.3, 0.4), (3.6, 2.2), (3.9, 0.9), (4.2, 1.7),
    (4.5, 0.6), (4.8, 2.0), (5.1, 1.2), (5.4, 2.3), (5.7, 0.85), (6.0, 1.5), (6.3, 1.0),
  )
  for (x, y) in cloud { circle((x, y), radius: 0.07, fill: palette.prismo, stroke: none) }
  line((0.15, 1.42), (w - 0.15, 1.18), stroke: (paint: regression-red, dash: "dashed", thickness: 1.4pt))
  content((0.1, h - 0.1), anchor: "north-west", text(size: 10pt, fill: luma(50))[bloco])
  content((w - 0.1, 0.1), anchor: "south-east", text(size: 10pt, fill: luma(50))[_offset_])
})

// 3. Com o offset monótono, o bloco previsto também o é: nenhum identificador se repete.
#let why-sequence() = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let cell = 0.8
  let gap = 0.1
  let x0 = 2.0
  let row(y, values, fills, stroke) = {
    for (i, v) in values.enumerate() {
      let x = x0 + i * (cell + gap)
      rect((x, y - 0.35), (x + cell, y + 0.35), radius: 0.06, fill: fills.at(i), stroke: stroke)
      content((x + cell / 2, y), text(size: 10.5pt, weight: "bold", v))
    }
  }
  let orange = rgb("#fdd0a2")
  let green = rgb("#c7e9c0")
  rect((0, 0), (6.6, 2.6), fill: white, stroke: none)
  content((0.05, 1.9), anchor: "west", text(size: 11pt)[_trace_])
  row(1.9, ("17", "4", "17", "9", "4"), (orange, green, orange, luma(240), green), 0.7pt + luma(110))
  content((0.05, 0.7), anchor: "west", text(size: 11pt)[regressão])
  row(0.7, ("812", "809", "806", "803", "800"), (extension-fill,) * 5, 0.8pt + regression-red)
})
