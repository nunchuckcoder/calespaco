;; SPDX-License-Identifier: MIT
;; Copyright (c) 2026 Osvaldo Cipriano (github.com/nunchuckcoder)

;;-----------------------------------------------------------------------------;;
;;                      Início do carregamento do módulo                       ;;
;;-----------------------------------------------------------------------------;;

(princ "\nIniciando carregamento de calcespaco.lsp...")

;;-----------------------------------------------------------------------------;;
;;                                Configuração                                 ;;
;;-----------------------------------------------------------------------------;;

;; Separador decimal usado na etiqueta e no CSV:
;;   ","  -> compatível com Excel em Português de Portugal (por defeito)
;;   "."  -> formato internacional
(if (not *CALCESPACO-DECIMAL*) (setq *CALCESPACO-DECIMAL* ","))

;;-----------------------------------------------------------------------------;;
;;              Inicialização VLAX e verificação de dependências               ;;
;;-----------------------------------------------------------------------------;;

(prompt "\nVerificando suporte a VLAX...")
(if (vl-catch-all-error-p (vl-catch-all-apply 'vl-load-com '()))
  (prompt "\n[Aviso] Este ambiente não suporta VLAX. O comando CALCESPACO não irá funcionar.")
  (prompt "\nVLAX carregado e ambiente pronto.")
)

;;-----------------------------------------------------------------------------;;
;;                          Função principal CALCESPACO                        ;;
;;-----------------------------------------------------------------------------;;

(defun c:CALCESPACO (/ *error* fmt escapecsv
                       doc ms undoOpen
                       entPiso area perim alturaParedes wallsArea
                       arPortas arJanelas arParedesExcl
                       len alturaPorta alturaJanela
                       insPt mtext txtStr csvPath csvFile needHeader nomeEspaco
                       p p1 p2 pts totalLenPortas perimExclPortas)

  ;; --={  Handler local de erros (Esc, falhas, etc.)  }=--

  (defun *error* (msg)
    (if csvFile (close csvFile))
    (if (and doc undoOpen) (vla-EndUndoMark doc))
    (if (and msg
             (not (member (strcase msg T)
                          '("function cancelled" "quit / exit abort"))))
      (princ (strcat "\n[Erro] " msg))
    )
    (princ)
  )

  ;; --={  Função auxiliar para formatar números (2 casas decimais)  }=--

  (defun fmt (v / s)
    (setq s (if v (rtos v 2 2) "0.00"))
    (if (and *CALCESPACO-DECIMAL*
             (/= *CALCESPACO-DECIMAL* ".")
             (vl-string-search "." s))
      (setq s (vl-string-subst *CALCESPACO-DECIMAL* "." s))
    )
    s
  )

  ;; --={  Função auxiliar para escapar campos do CSV  }=--
  ;; Se o texto contiver ";" ou aspas, envolve em aspas e duplica aspas internas.

  (defun escapecsv (s / r i c)
    (if (or (vl-string-search ";" s) (vl-string-search "\"" s))
      (progn
        (setq r "" i 0)
        (while (< i (strlen s))
          (setq c (substr s (1+ i) 1))
          (setq r (strcat r (if (= c "\"") "\"\"" c)))
          (setq i (1+ i))
        )
        (strcat "\"" r "\"")
      )
      s
    )
  )

  ;; --={  Ambiente VLA e marca de undo (CTRL+Z único)  }=--

  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object)))
  (setq ms (vla-get-ModelSpace doc))
  (vla-StartUndoMark doc)
  (setq undoOpen T)

  ;; --={  Perguntar o nome do espaço  }=--

  (setq nomeEspaco (getstring T "\nDigite o nome do espaço: "))
  (if (= nomeEspaco "") (setq nomeEspaco "Espaço"))

  ;; --------------------------------------------------------------------------;;
  ;;                           Desenhar o pavimento                            ;;
  ;; --------------------------------------------------------------------------;;

  (princ "\nDesenhar o pavimento (clique os vértices, Enter para terminar): ")
  (setq pts '())
  (while (setq p (getpoint (if pts
                             "\nClique próximo vértice ou Enter para fechar: "
                             "\nClique o primeiro vértice: ")))
    (setq pts (append pts (list p)))
  )

  ;; --={  Verificar se temos pelo menos 3 pontos  }=--

  (if (< (length pts) 3)
    (princ "\nO pavimento precisa de pelo menos 3 pontos. Operação cancelada.")
    (progn

      ;; --={  Criar polilinha fechada para o pavimento  }=--

      (setq entPiso
            (entmakex
              (append
                (list (cons 0 "LWPOLYLINE")
                      (cons 100 "AcDbEntity")
                      (cons 100 "AcDbPolyline")
                      (cons 90 (length pts)) ; número de vértices
                      (cons 70 1))           ; bit 1 = fechada
                (mapcar '(lambda (pt) (cons 10 (list (car pt) (cadr pt)))) pts)
              )
            )
      )

      (if (not entPiso)
        (princ "\nErro: não foi possível criar a polilinha do pavimento.")
        (progn

          ;; --={  Calcular área e perímetro do pavimento  }=--

          (setq area  (vlax-curve-getArea entPiso))
          (setq perim (vlax-curve-getDistAtParam entPiso (vlax-curve-getEndParam entPiso)))
          (princ (strcat "\nÁrea do pavimento: " (fmt area) " m²"))
          (princ (strcat "\nPerímetro do pavimento: " (fmt perim) " ml"))

          ;; --={  Perguntar altura das paredes  }=--

          (initget 6) ; não aceitar zero nem valores negativos
          (setq alturaParedes (getreal "\nIndique a altura das paredes (m) <2.7>: "))
          (if (not alturaParedes) (setq alturaParedes 2.7)) ; se não definir, assume 2.7
          (setq wallsArea (* perim alturaParedes))          ; área total das paredes

          ;; ------------------------------------------------------------------;;
          ;;                    PORTAS (indicar e calcular áreas)               ;;
          ;; ------------------------------------------------------------------;;

          (setq arPortas 0.0)
          (setq totalLenPortas 0.0) ; comprimento total das portas
          (while (setq p1 (getpoint "\nClique o ponto inicial da PORTA (Enter para terminar): "))
            (setq p2 (getpoint p1 "\nClique o ponto final da PORTA: "))
            (if p2
              (progn
                (setq len (distance p1 p2))
                (initget 6)
                (setq alturaPorta (getreal (strcat "\nAltura desta porta (m) [comprimento = "
                                                   (fmt len) " m] <2.1>: ")))
                (if (not alturaPorta) (setq alturaPorta 2.1))    ; se não definir, assume 2.1
                (setq arPortas (+ arPortas (* len alturaPorta))) ; acumular área
                (setq totalLenPortas (+ totalLenPortas len))     ; acumular comprimento
              )
            )
          )

          ;; ------------------------------------------------------------------;;
          ;;                    JANELAS (indicar e calcular áreas)              ;;
          ;; ------------------------------------------------------------------;;

          (setq arJanelas 0.0)
          (while (setq p1 (getpoint "\nClique o ponto inicial da JANELA (Enter para terminar): "))
            (setq p2 (getpoint p1 "\nClique o ponto final da JANELA: "))
            (if p2
              (progn
                (setq len (distance p1 p2))
                (initget 6)
                (setq alturaJanela (getreal (strcat "\nAltura desta janela (m) [comprimento = "
                                                    (fmt len) " m] <1.2>: ")))
                (if (not alturaJanela) (setq alturaJanela 1.2))     ; se não definir, assume 1.2
                (setq arJanelas (+ arJanelas (* len alturaJanela))) ; acumular área
              )
            )
          )

          ;; --={  Calcular área das paredes excluindo portas e janelas  }=--

          (setq arParedesExcl (- wallsArea arPortas arJanelas))
          (if (< arParedesExcl 0.0)
            (princ "\n[Aviso] A área dos vãos excede a área total das paredes. Verifique as medições.")
          )

          ;; --={  Calcular perímetro excluindo portas  }=--

          (setq perimExclPortas (- perim totalLenPortas))
          (if (< perimExclPortas 0.0)
            (princ "\n[Aviso] O comprimento das portas excede o perímetro. Verifique as medições.")
          )

          ;; --={  Texto no desenho (MText usa \\P como quebra de linha)  }=--

          (setq txtStr (strcat
            nomeEspaco "\\P"
            "Área de pavimento: " (fmt area) " m²\\P"
            "Área de tecto: " (fmt area) " m²\\P"
            "Perímetro do pavimento: " (fmt perim) " ml\\P"
            "Perímetro (excluindo portas): " (fmt perimExclPortas) " ml\\P"
            "Área total das paredes: " (fmt wallsArea) " m²\\P"
            "Área das paredes (excluindo vãos): " (fmt arParedesExcl) " m²\\P"
            "Área das janelas: " (fmt arJanelas) " m²\\P"
            "Área das portas: " (fmt arPortas) " m²"
          ))

          ;; --={  Pedir ponto de inserção da etiqueta  }=--

          (setq insPt (getpoint "\nIndique o ponto de inserção para a etiqueta: "))
          (if (not insPt) (setq insPt (list 0.0 0.0 0.0)))
          (setq mtext (vla-AddMText ms (vlax-3d-point insPt) 0.0 txtStr))
          (vla-put-Color mtext 1) ; vermelho

          ;; --={  Exportar CSV seguro  }=--

          (setq csvPath (getfiled "Guardar CSV como" "resultado" "csv" 1))
          (if (and csvPath (/= csvPath ""))
            (progn

              ;; --={  Verificar se o ficheiro existe (se não, escrever cabeçalho)  }=--

              (setq needHeader (not (findfile csvPath)))

              ;; --={  Abrir o ficheiro em append (cria se não existir)  }=--

              (setq csvFile (open csvPath "a"))
              (if csvFile
                (progn

                  ;; --={  Escrever cabeçalho se necessário  }=--

                  (if needHeader
                    (write-line
                      "Nome Espaço;Área Pavimento;Área Tecto;Perímetro;Perímetro (excluindo portas);Área Paredes Total;Área Portas;Área Janelas;Área Paredes (excluindo vãos)"
                      csvFile
                    )
                  )

                  ;; --={  Escrever os dados  }=--

                  (write-line
                    (strcat (escapecsv nomeEspaco) ";"
                            (fmt area) ";"
                            (fmt area) ";"
                            (fmt perim) ";"
                            (fmt perimExclPortas) ";"
                            (fmt wallsArea) ";"
                            (fmt arPortas) ";"
                            (fmt arJanelas) ";"
                            (fmt arParedesExcl))
                    csvFile
                  )
                  (close csvFile)
                  (setq csvFile nil)
                  (princ (strcat "\nCSV guardado em: " csvPath))
                )
                (princ "\nErro: não foi possível criar ou abrir o ficheiro CSV. Verifique se está aberto noutro programa.")
              )
            )
            (princ "\nExportação CSV cancelada.")
          )

          ;; --={  Resumo no command line  }=--

          (princ (strcat "\n" nomeEspaco))
          (princ (strcat "\nÁrea de pavimento: " (fmt area) " m²"))
          (princ (strcat "\nÁrea de tecto: " (fmt area) " m²"))
          (princ (strcat "\nPerímetro do pavimento: " (fmt perim) " ml"))
          (princ (strcat "\nPerímetro (excluindo portas): " (fmt perimExclPortas) " ml"))
          (princ (strcat "\nÁrea total das paredes: " (fmt wallsArea) " m²"))
          (princ (strcat "\nÁrea das paredes (excluindo vãos): " (fmt arParedesExcl) " m²"))
          (princ (strcat "\nÁrea das janelas: " (fmt arJanelas) " m²"))
          (princ (strcat "\nÁrea das portas: " (fmt arPortas) " m²"))
        )
      )
    )
  )

  ;; --={  Fechar marca de undo  }=--

  (if undoOpen
    (progn
      (vla-EndUndoMark doc)
      (setq undoOpen nil)
    )
  )
  (princ)
)

;;-----------------------------------------------------------------------------;;
;;                      Mensagem Final ao carregar o LISP                      ;;
;;-----------------------------------------------------------------------------;;

(prompt "\nMódulo calcespaco.lsp v1.1 carregado com sucesso.\nUse CALCESPACO para executar os comandos.\nCriado por NunchuckCoder.\n")
(princ)
