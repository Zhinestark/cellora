/// scr_texturas — En la memoria gráfica solo está lo que usa la pantalla actual.
/// Grupos (Herramientas > Grupos de texturas):
///   Default  iconos, cofres e interfaz: siempre cargado
///   Portada  escena de inicio: se suelta al entrar en el laboratorio
///   Partida  obras, herramientas de rol, escenarios y ápices: se carga al empezar y se suelta al volver al laboratorio
///   Habitat  comidas, terreno, decoraciones y huevos: se carga al abrir el hábitat y se suelta al empezar una partida
///   Fauna    salvajes e invasoras tal como salen en la partida: se carga con la partida y con el hábitat, y se suelta al volver al laboratorio
///   Fauna_<especie>  cada mascota en todas sus etapas: solo las que hay en el hábitat o van a la partida (fau_texturas)
///   Virus_<especie>  cada criatura contaminada: solo las que lleva el bando vírico en esa partida
/// Si una pantalla dibuja algo de un grupo suelto (la tienda enseña decoraciones, la ficha enseña obras), GameMaker lo sube en ese momento.
/// Un sprite nuevo va en el grupo de la pantalla que lo usa, no en Default.
///
/// Los grupos NO son "Dynamic": esos se leen en segundo plano y, mientras llegan, GameMaker dibuja una textura equivocada. Aquí muchos
/// dibujos se guardan una sola vez en un lienzo (pasto, suelo, sellos), así que el error se quedaba pintado.
/// Formato QOI y no BZ2: la descarga pesa unos 6 MB más, pero cargar una pantalla tarda la sexta parte.

function tex_cargar(g) {
	var t = get_timer();
	texture_prefetch(g);
	if (global.selftest >= 0) show_debug_message("TEXTURAS carga " + g + " ms=" + string((get_timer() - t) / 1000));
}
function tex_soltar(g) { texture_flush(g); }
