INSERT INTO usuarios (
    nombre,
    correo,
    contrasena,
    rol,
    direccion,
    telefono
) VALUES (
    'Taller Raiz Andina',
    'taller@tramaviva.local',
    '$2y$12$7SJj9FbEDbE.llGf3XGtZunWOWrTbjG84lp2I5ad9QeFrA8erwSwW',
    'vendedor',
    'Villa de Leyva, Boyaca',
    '3000000000'
);

INSERT INTO productos (
    nombre,
    descripcion,
    precio,
    stock,
    imagen,
    vendedor_id
) VALUES
    (
        'Mochila de hilo terracota',
        'Mochila tejida a mano con patrones geometricos y tonos calidos.',
        89000.00,
        8,
        NULL,
        1
    ),
    (
        'Aretes de ceramica Luna',
        'Aretes livianos moldeados y esmaltados artesanalmente.',
        32000.00,
        15,
        NULL,
        1
    ),
    (
        'Taza de barro Niebla',
        'Taza de ceramica de alta temperatura con acabado mate.',
        45000.00,
        10,
        NULL,
        1
    ),
    (
        'Canasto de fique Aurora',
        'Canasto tejido en fique natural para organizar objetos del hogar.',
        67000.00,
        6,
        NULL,
        1
    ),
    (
        'Vela de cera de abeja Bosque',
        'Vela artesanal de cera natural con aroma suave a hierbas.',
        28000.00,
        20,
        NULL,
        1
    );
