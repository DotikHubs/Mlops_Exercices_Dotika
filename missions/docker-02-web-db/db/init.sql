-- Ce fichier est joué une seule fois, à la toute première création de la base.
-- Si tu le modifies après coup, il faudra détruire le volume pour qu'il rejoue.

create table livres (
  id     serial primary key,
  titre  text not null,
  auteur text not null,
  annee  int  not null
);

insert into livres (titre, auteur, annee) values
  ('Frankenstein',              'Mary Shelley',        1818),
  ('Les Misérables',            'Victor Hugo',         1862),
  ('Guerre et Paix',            'Léon Tolstoï',        1869),
  ('Middlemarch',               'George Eliot',        1872),
  ('Le Portrait de Dorian Gray','Oscar Wilde',         1890),
  ('Dracula',                   'Bram Stoker',         1897),
  ('La Métamorphose',           'Franz Kafka',         1915),
  ('Mrs Dalloway',              'Virginia Woolf',      1925),
  ('Le Grand Gatsby',           'F. Scott Fitzgerald', 1925),
  ('Autant en emporte le vent', 'Margaret Mitchell',   1936),
  ('Le Petit Prince',           'Antoine de Saint-Exupéry', 1943),
  ('1984',                      'George Orwell',       1949);
