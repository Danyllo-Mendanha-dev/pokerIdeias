insert into public.cards (title, description, category, xp_reward)
select seed.title, seed.description, seed.category, seed.xp_reward
from (
  values
    ('Call da Coragem', 'Envie uma mensagem que voce vem adiando e registre a confirmacao do envio.', 'Coragem', 45),
    ('Royal Flush de Ideias', 'Liste cinco ideias novas para um projeto e fotografe o rascunho.', 'Criatividade', 35),
    ('Mesa Limpa', 'Organize uma area pequena do seu ambiente e fotografe o antes/depois.', 'Produtividade', 30),
    ('Blind de Gratidao', 'Escreva tres motivos de gratidao do dia e registre a anotacao.', 'Bem-estar', 25),
    ('Sequencia de Foco', 'Complete duas rodadas de 15 minutos de foco e fotografe o timer final.', 'Foco', 50)
) as seed(title, description, category, xp_reward)
where not exists (
  select 1
  from public.cards c
  where lower(c.title) = lower(seed.title)
);
