// Abre en una pestaña nueva los enlaces que salen de este sitio.
// La raíz se deduce de la ruta de este fichero, así que funciona igual
// en local y publicado, y los apuntes de IABD cuentan como externos.
const raiz = new URL("..", document.currentScript.src).href;

document$.subscribe(() => {
    document.querySelectorAll("a[href^='http']").forEach((enlace) => {
        if (!enlace.href.startsWith(raiz)) {
            enlace.target = "_blank";
            enlace.rel = "noopener";
        }
    });
});
