# ROTA Cloud V19

Use HTTPS para abrir `cloud.html`. O botão no início de `index.html` mantém a versão local disponível. Para hospedar, publique os dois arquivos juntos em um servidor estático com HTTPS, como GitHub Pages. O catálogo fica fora do repositório.

## Ativação em um projeto Supabase dedicado

1. Crie um projeto vazio e execute `rota.sql` uma vez no SQL Editor. Mantenha o bucket rota-private privado. Desative o cadastro público no Auth.
2. Em Authentication → Users, crie uma conta confirmada por pessoa. Copie o UID e execute o comando abaixo no SQL Editor. Use admin para o responsável e team para os demais.

```sql
insert into public.rota_members(user_id,role)
values ('SUBSTITUA_PELO_UID','admin')
on conflict(user_id) do update set role=excluded.role;
```

3. Abra o ROTA Cloud. Em Conexão com o Supabase, informe a URL do projeto e a chave publicável sb_publishable_… em cada aparelho. Nunca use uma chave secreta. Faça login. A sessão fica na aba.
4. Com o catálogo vazio, toque dez vezes em ROTA, selecione o pacote privado .rota e confira os totais antes de confirmar. O pacote contém dados legíveis e deve permanecer em local restrito. Também é possível iniciar apenas com CSV ou XLSX, sem o índice visual inicial.
5. Para atualizações posteriores, importe CSV ou XLSX como administrador. Os SKUs ausentes continuam cadastrados. Se outra pessoa publicou primeiro, atualize a página e repita a importação. Um upload interrompido pode deixar um pacote órfão no bucket. Confira rota_state.pack antes de remover arquivos.
6. Em outro aparelho, entre com a conta da equipe. Verifique a pesquisa e vincule uma foto de teste. A atualização ocorre ao voltar à aba, a cada minuto ou pelo botão Atualizar. Os membros podem substituir as próprias fotos. O administrador pode substituir ou excluir qualquer foto vinculada.

## Operação

Todas as contas liberadas têm leitura do catálogo inteiro. Para revogar o acesso, remova a linha em rota_members e desative a conta no Auth. Dados já baixados podem continuar disponíveis. Os dez toques são um atalho, e o banco verifica as permissões. Favoritos e histórico são locais por usuário. Use Sair em aparelhos compartilhados.

O pacote inicial fica no Storage. Os itens pesquisáveis ficam em rota_products e as fotos vinculadas com seus vetores em rota_photos. Fotos vinculadas anteriormente apenas no navegador da versão local exigem novo cadastro. O app consulta imagens externas pelo código de referência quando necessário e carrega bibliotecas e modelos pela internet. A comparação visual ocorre no aparelho. Confirme o SKU por etiqueta quando houver variações de tamanho.
