// Tema dos slides da defesa.
//
// Cada slide lógico pode ocupar várias páginas (passos), mantendo o mesmo número no rodapé.
// O passo corrente é guardado num estado, que as funções `only` e `uncover` consultam para
// decidir o que mostrar, de modo a que o conteúdo de um slide se escreva uma única vez.

#let palette = (
  accent: rgb("#1a6fc4"),
  rule: rgb("#7db3e8"),
  callout: rgb("#8cc0ef"),
  soft: rgb("#e6f0fb"),
  mark: rgb("#e3120b"),
  muted: luma(105),
  faint: luma(150),
  // as mesmas cores das figuras da dissertação
  prismo: rgb("#1f4e79"),
  fio: rgb("#e08214"),
  vdbench: rgb("#8c8c8c"),
  // células das tabelas de comparação
  yes: rgb("#cfe8c9"),
  no: rgb("#f5cdc9"),
  partial: rgb("#fbe9b4"),
  // linguagem visual dos diagramas da dissertação
  unique-fill: rgb("#d5e8d4"),
  unique-stroke: rgb("#82b366"),
  dup-fill: rgb("#dae8fc"),
  dup-stroke: rgb("#6c8ebf"),
  system-fill: luma(225),
)

// Com `--input notes=right`, cada página duplica de largura e a metade direita mostra as notas
// do apresentador, formato que o pdfpc (`--notes=right`) e o pympress apresentam no ecrã do
// orador. Sem esta opção, as notas são ignoradas e o PDF serve para projetar.
#let with-notes = sys.inputs.at("notes", default: "none") == "right"
#let slide-width = 297mm
#let slide-height = 167.0625mm
#let margin = (left: 1.9cm, right: 1.9cm, top: 0.65cm, bottom: 0.55cm)

#let meta = state("deck-meta", (:))
#let subslide = state("deck-subslide", 1)
#let section-name = state("deck-section", none)
#let logical = counter("deck-slide")

// ---------------------------------------------------------------------------
// Passos
// ---------------------------------------------------------------------------

// Um passo é visível segundo `spec`: um inteiro (só esse passo), um array de passos,
// ou uma cadeia "a-b", "a-" ou "-b" (intervalo, aberto num dos lados).
#let matches(spec, s) = {
  if type(spec) == int { s == spec } else if type(spec) == array { spec.contains(s) } else {
    let parts = spec.split("-")
    let lo = if parts.at(0) == "" { 1 } else { int(parts.at(0)) }
    let hi = if parts.len() == 1 { lo } else if parts.at(1) == "" { 1000 } else { int(parts.at(1)) }
    s >= lo and s <= hi
  }
}

// Mostra o conteúdo apenas nos passos indicados, sem lhe reservar espaço nos restantes.
#let only(spec, body) = context { if matches(spec, subslide.get()) { body } }

// Mostra o conteúdo nos passos indicados e reserva-lhe o espaço nos restantes. Os marcadores
// das listas definidos por `set` não herdam o `hide`, pelo que são redefinidos aqui.
#let uncover(spec, body) = context {
  if matches(spec, subslide.get()) { body } else {
    set list(marker: (hide[•], hide[‣]))
    set enum(numbering: (..n) => hide(numbering("1.", ..n)))
    hide(body)
  }
}

// Passa o passo corrente a uma função, para os diagramas que se constroem progressivamente.
#let with-step(f) = context f(subslide.get())

// Parte das notas associada a um passo: destacada enquanto esse passo está no ecrã e
// esbatida nos restantes, para que o orador saiba sempre em que ponto do guião está.
#let cue(spec, body) = context {
  let on = matches(spec, subslide.get())
  block(
    width: 100%,
    inset: (left: 0.7em, y: 0.25em),
    above: 0.75em,
    below: 0.75em,
    stroke: (left: 3.5pt + if on { palette.accent } else { luma(215) }),
    text(fill: if on { black } else { luma(150) }, body),
  )
}

// ---------------------------------------------------------------------------
// Estrutura
// ---------------------------------------------------------------------------

#let section(name) = section-name.update(name)

#let deck(
  title: none,
  short-title: none,
  author: none,
  short-author: none,
  date: none,
  body,
) = {
  set document(title: title, author: author)
  set page(
    width: if with-notes { 2 * slide-width } else { slide-width },
    height: slide-height,
    margin: if with-notes { margin + (right: slide-width + margin.right) } else { margin },
  )
  set text(font: "Inter", size: 17pt, lang: "pt", region: "pt")
  set par(leading: 0.5em, spacing: 0.85em)
  set list(marker: ([•], [‣]), indent: 0.3em, body-indent: 0.45em, spacing: 0.6em)
  set enum(indent: 0.3em, body-indent: 0.45em, spacing: 0.6em)
  set table(stroke: 0.6pt + luma(170))
  set strong(delta: 300)
  show raw: set text(font: "DejaVu Sans Mono")
  meta.update((title: title, short-title: short-title, short-author: short-author, date: date))
  body
}

#let header() = context {
  let m = meta.get()
  set text(size: 9.5pt)
  block(
    width: 100%,
    inset: (bottom: 5pt),
    stroke: (bottom: 1.3pt + palette.rule),
    grid(
      columns: (auto, 1fr),
      align: (left, right),
      [Dissertação de Mestrado],
      [#m.short-title #h(0.25em)#text(fill: luma(110))[|]#h(0.25em) #text(fill: palette.accent, section-name.get())],
    ),
  )
}

#let footer() = context {
  let m = meta.get()
  set text(size: 9.5pt)
  grid(columns: (1fr, auto), [#m.short-author, #m.date], str(logical.get().first()))
}

// Painel de notas, colocado na metade direita da página quando as notas estão ativas.
#let notes-panel(title, step, steps, body) = place(
  top + left,
  dx: slide-width - margin.left,
  dy: -margin.top,
  context {
    let current = here().page()
    let next = query(<deck-slide-title>).find(m => m.location().page() > current)
    block(
      width: slide-width,
      height: slide-height,
      fill: luma(250),
      stroke: (left: 1.5pt + palette.rule),
      inset: (x: 1.4cm, top: 0.8cm, bottom: 0.7cm),
      {
        set text(size: 15pt)
        set par(leading: 0.55em, spacing: 0.8em)
        set list(spacing: 0.55em)
        grid(
          columns: (1fr, auto),
          text(size: 11pt, fill: luma(80))[*#logical.get().first()* · #title],
          text(size: 11pt, fill: luma(80), if steps > 1 [passo #step de #steps]),
        )
        v(-0.3em)
        line(length: 100%, stroke: 0.8pt + luma(190))
        if body == none { text(fill: luma(150))[Sem notas.] } else { body }
        place(bottom + left, text(size: 11pt, fill: luma(80))[A seguir: #if next == none [fim] else { next.value }])
      },
    )
  },
)

// Slide com cabeçalho, título e rodapé, repetido em `steps` páginas. Recebe o conteúdo e,
// opcionalmente, um segundo bloco com as notas do apresentador:
//   #slide(title: [...])[conteúdo][notas]
// O conteúdo fica centrado na vertical; `valign: top` mantém-no junto ao título, necessário
// quando há anotações colocadas em posições fixas sobre um gráfico.
#let slide(title: none, steps: 1, valign: horizon, ..args) = {
  let body = args.pos().at(0)
  let notes = args.pos().at(1, default: none)
  for i in range(1, steps + 1) {
    page({
      if i == 1 {
        logical.step()
        [#metadata(title) <deck-slide-title>]
      }
      subslide.update(i)
      if with-notes { notes-panel(title, i, steps, notes) }
      grid(
        rows: (auto, auto, 1fr, auto),
        header(),
        if title != none {
          block(inset: (top: 9pt), text(size: 23pt, weight: "bold", title))
        },
        // o alinhamento vertical aplica-se ao conteúdo como um todo e não se propaga aos
        // blocos interiores, como os cartões de altura fixa
        // alinhado ao topo, o bloco ocupa a altura toda, para que `place(bottom)` fique no fundo do slide
        block(width: 100%, height: 100%, inset: (top: 14pt, bottom: 6pt), align(valign, block(width: 100%, height: if valign == top { 100% } else { auto }, {
          set align(left + top)
          body
        }))),
        footer(),
      )
    })
  }
}

// Slide sem cabeçalho nem título, para a capa e o encerramento.
#let plain-slide(title: none, ..args) = page({
  logical.step()
  [#metadata(title) <deck-slide-title>]
  subslide.update(1)
  if with-notes { notes-panel(title, 1, 1, args.pos().at(1, default: none)) }
  args.pos().at(0)
})

// ---------------------------------------------------------------------------
// Elementos
// ---------------------------------------------------------------------------

// Caixa azul de anotação, colocada por cima do conteúdo na posição indicada.
// Caixa azul de anotação. Por omissão encolhe ao texto, pelo que as quebras de linha se
// escolhem no próprio texto; o código em linha fica com o tamanho do texto à volta.
#let callout(body, width: auto, size: 14.5pt) = box(
  fill: palette.soft,
  stroke: 1pt + palette.rule,
  radius: 6pt,
  inset: (x: 10pt, y: 7pt),
  width: width,
  {
    show raw: set text(size: size * 0.95)
    align(left, text(size: size, body))
  },
)

#let note-at(dx, dy, width: auto, size: 14.5pt, body) = place(
  top + left,
  dx: dx,
  dy: dy,
  callout(width: width, size: size, body),
)

// Mensagem de fecho de um slide, centrada e a toda a largura.
#let banner(body, size: 17pt) = align(center, block(
  fill: palette.soft,
  stroke: 1pt + palette.rule,
  radius: 6pt,
  inset: (x: 16pt, y: 10pt),
  text(size: size, weight: "bold", body),
))

// Caixa arredondada para conclusões parciais.
#let takeaway(label, body, size: 16pt) = block(
  fill: palette.soft,
  stroke: 1pt + palette.rule,
  radius: 7pt,
  inset: 11pt,
  width: 100%,
  text(size: size)[*#label:* #body],
)

// Referência discreta no fundo do slide, em vez de nota de rodapé, para que o número não
// avance a cada passo.
#let source(body) = place(bottom + left, text(size: 10pt, fill: luma(90), body))

// Pequena etiqueta arredondada.
#let pill(body, fill: palette.soft, stroke: none, size: 12pt) = box(
  fill: fill,
  stroke: stroke,
  radius: 3pt,
  inset: (x: 5pt, y: 3pt),
  baseline: 3pt,
  text(size: size, body),
)

// Bloco de configuração YAML, com o mesmo aspeto das listagens da dissertação.
#let code(body, size: 11pt, width: auto) = block(
  fill: luma(238),
  stroke: 0.8pt + luma(150),
  radius: 4pt,
  inset: 8pt,
  width: width,
  {
    // o raw aplica 0.8em por omissão, pelo que o tamanho é fixado diretamente
    show raw: set text(size: size)
    body
  },
)

// Cartão com título, usado para enumerar alternativas lado a lado.
#let card(title, body, fill: white, stroke: 1pt + luma(160), title-fill: palette.soft, height: auto) = block(
  width: 100%,
  height: height,
  stroke: stroke,
  radius: 5pt,
  fill: fill,
  clip: true,
  stack(
    block(width: 100%, fill: title-fill, inset: (x: 9pt, y: 7pt), text(weight: "bold", title)),
    block(width: 100%, inset: 9pt, body),
  ),
)

// Células das tabelas de comparação entre ferramentas.
#let yes = table.cell(fill: palette.yes)[Sim]
#let no = table.cell(fill: palette.no)[Não]
#let partial(body) = table.cell(fill: palette.partial, body)
