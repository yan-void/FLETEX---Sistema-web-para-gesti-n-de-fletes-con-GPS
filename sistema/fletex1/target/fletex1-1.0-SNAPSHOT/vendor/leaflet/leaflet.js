/*
 * Motor de mapa local de FLETEX.
 * Implementa el subconjunto de la API de Leaflet utilizado por el proyecto para evitar dependencias CDN.
 * Los mosaicos y servicios de rutas siguen siendo APIs externas de OpenStreetMap/OSRM.
 */
(function(global){
'use strict';
var TILE=256, MAX_LAT=85.05112878;
function clamp(v,a,b){return Math.max(a,Math.min(b,v));}
function normLatLng(v){
  if(Array.isArray(v)) return {lat:Number(v[0]),lng:Number(v[1])};
  if(v&&typeof v==='object') return {lat:Number(v.lat),lng:Number(v.lng)};
  return {lat:0,lng:0};
}
function project(ll,z){
  ll=normLatLng(ll); var lat=clamp(ll.lat,-MAX_LAT,MAX_LAT), scale=TILE*Math.pow(2,z);
  var x=(ll.lng+180)/360*scale, s=Math.sin(lat*Math.PI/180);
  var y=(0.5-Math.log((1+s)/(1-s))/(4*Math.PI))*scale;
  return {x:x,y:y};
}
function unproject(p,z){
  var scale=TILE*Math.pow(2,z), lng=p.x/scale*360-180;
  var n=Math.PI-2*Math.PI*p.y/scale, lat=180/Math.PI*Math.atan(Math.sinh(n));
  return {lat:lat,lng:lng};
}
function Bounds(points){this.points=(points||[]).map(normLatLng);}
Bounds.prototype.extend=function(p){this.points.push(normLatLng(p));return this;};
Bounds.prototype.getSouthWest=function(){var lats=this.points.map(function(p){return p.lat;}),lngs=this.points.map(function(p){return p.lng;});return {lat:Math.min.apply(null,lats),lng:Math.min.apply(null,lngs)};};
Bounds.prototype.getNorthEast=function(){var lats=this.points.map(function(p){return p.lat;}),lngs=this.points.map(function(p){return p.lng;});return {lat:Math.max.apply(null,lats),lng:Math.max.apply(null,lngs)};};
Bounds.prototype.getCenter=function(){var sw=this.getSouthWest(),ne=this.getNorthEast();return {lat:(sw.lat+ne.lat)/2,lng:(sw.lng+ne.lng)/2};};
function Map(id){
  this.el=typeof id==='string'?document.getElementById(id):id;
  if(!this.el) throw new Error('Contenedor de mapa no encontrado');
  this.el.classList.add('leaflet-container'); this.el.innerHTML='';
  this.center={lat:-25.2637,lng:-57.5759}; this.zoom=13; this.layers=[]; this.events={}; this.tileLayer=null;
  this.tilePane=document.createElement('div');this.tilePane.className='leaflet-tile-pane';this.el.appendChild(this.tilePane);
  this.overlayPane=document.createElement('div');this.overlayPane.className='leaflet-overlay-pane';this.el.appendChild(this.overlayPane);
  this.markerPane=document.createElement('div');this.markerPane.className='leaflet-marker-pane';this.el.appendChild(this.markerPane);
  this.attr=document.createElement('div');this.attr.className='leaflet-attribution-lite';this.attr.innerHTML='© OpenStreetMap';this.el.appendChild(this.attr);
  this._bind(); this._render();
}
Map.prototype._containerPoint=function(e){
  var r=this.el.getBoundingClientRect();
  var sx=r.width/(this.el.offsetWidth||this.el.clientWidth||r.width)||1;
  var sy=r.height/(this.el.offsetHeight||this.el.clientHeight||r.height)||1;
  return {x:(e.clientX-r.left)/sx-(this.el.clientLeft||0),y:(e.clientY-r.top)/sy-(this.el.clientTop||0)};
};
Map.prototype._bind=function(){
  var self=this,pressed=false,moved=false,start=null,startCenter=null,pointerId=null;
  var usePointer=!!global.PointerEvent;
  var downEvent=usePointer?'pointerdown':'mousedown';
  var moveEvent=usePointer?'pointermove':'mousemove';
  var upEvent=usePointer?'pointerup':'mouseup';
  function isControl(e){return e.target&&e.target.closest&&e.target.closest('.leaflet-marker, .leaflet-attribution-lite');}
  this._click=function(e){
    if(moved||isControl(e)||(e.button!=null&&e.button!==0))return;
    var point=self._containerPoint(e),p=self._topLeft();
    var ll=unproject({x:p.x+point.x,y:p.y+point.y},self.zoom);
    (self.events.click||[]).forEach(function(fn){fn({latlng:ll,originalEvent:e});});
  };
  this.el.addEventListener('click',this._click);
  this._down=function(e){
    if(pressed||e.button!==0||e.isPrimary===false||isControl(e))return;
    pressed=true;moved=false;pointerId=e.pointerId;
    start={x:e.clientX,y:e.clientY,point:self._containerPoint(e)};startCenter=project(self.center,self.zoom);
  };
  this._move=function(e){
    if(!pressed||(usePointer&&e.pointerId!==pointerId))return;
    var dx=e.clientX-start.x,dy=e.clientY-start.y;
    // Una pequena variacion al pulsar no debe convertirse en un arrastre.
    if(!moved&&dx*dx+dy*dy<=25)return;
    moved=true;
    var point=self._containerPoint(e);
    self.center=unproject({x:startCenter.x-(point.x-start.point.x),y:startCenter.y-(point.y-start.point.y)},self.zoom);self._render();
  };
  this._up=function(e){
    if(!pressed||(usePointer&&e.pointerId!==pointerId))return;
    var dx=e.clientX-start.x,dy=e.clientY-start.y;
    if(dx*dx+dy*dy>25)moved=true;
    pressed=false;pointerId=null;
    // Se conserva moved hasta la siguiente pulsacion para descartar solo el clic del arrastre.
  };
  this._cancel=function(e){
    if(usePointer&&e.type==='pointercancel'&&e.pointerId!==pointerId)return;
    pressed=false;moved=true;pointerId=null;
  };
  this.el.addEventListener(downEvent,this._down);
  window.addEventListener(moveEvent,this._move);window.addEventListener(upEvent,this._up);
  if(usePointer)window.addEventListener('pointercancel',this._cancel);
  window.addEventListener('blur',this._cancel);
  this._wheel=function(e){e.preventDefault();self.zoom=clamp(self.zoom+(e.deltaY<0?1:-1),2,19);self._render();};
  this.el.addEventListener('wheel',this._wheel,{passive:false});
  this._unbind=function(){
    self.el.removeEventListener('click',self._click);self.el.removeEventListener(downEvent,self._down);
    self.el.removeEventListener('wheel',self._wheel);
    window.removeEventListener(moveEvent,self._move);window.removeEventListener(upEvent,self._up);
    if(usePointer)window.removeEventListener('pointercancel',self._cancel);
    window.removeEventListener('blur',self._cancel);
    pressed=false;pointerId=null;
  };
};
Map.prototype._topLeft=function(){var c=project(this.center,this.zoom),w=this.el.clientWidth||600,h=this.el.clientHeight||400;return{x:c.x-w/2,y:c.y-h/2};};
Map.prototype._renderTiles=function(){
  this.tilePane.innerHTML=''; if(!this.tileLayer)return;
  var top=this._topLeft(),w=this.el.clientWidth||600,h=this.el.clientHeight||400,z=this.zoom,n=Math.pow(2,z);
  var minX=Math.floor(top.x/TILE),maxX=Math.floor((top.x+w)/TILE),minY=Math.floor(top.y/TILE),maxY=Math.floor((top.y+h)/TILE);
  for(var y=minY;y<=maxY;y++){if(y<0||y>=n)continue;for(var x=minX;x<=maxX;x++){
    var xx=((x%n)+n)%n, url=this.tileLayer.url.replace('{s}','a').replace('{z}',z).replace('{x}',xx).replace('{y}',y);
    var img=document.createElement('img');img.alt='';img.draggable=false;img.src=url;img.style.left=(x*TILE-top.x)+'px';img.style.top=(y*TILE-top.y)+'px';this.tilePane.appendChild(img);
  }}
};
Map.prototype._render=function(){this._renderTiles();for(var i=0;i<this.layers.length;i++)if(this.layers[i]._render)this.layers[i]._render();};
Map.prototype.setView=function(center,zoom){this.center=normLatLng(center);if(zoom!=null)this.zoom=clamp(Number(zoom),2,19);this._render();return this;};
Map.prototype.on=function(name,fn){(this.events[name]||(this.events[name]=[])).push(fn);return this;};
Map.prototype.addLayer=function(layer){if(this.layers.indexOf(layer)<0)this.layers.push(layer);layer.map=this;if(layer._mount)layer._mount();if(layer._render)layer._render();return this;};
Map.prototype.removeLayer=function(layer){var i=this.layers.indexOf(layer);if(i>=0)this.layers.splice(i,1);if(layer&&layer._remove)layer._remove();return this;};
Map.prototype.invalidateSize=function(){this._render();return this;};
Map.prototype.fitBounds=function(bounds,opt){
  if(!(bounds instanceof Bounds))bounds=new Bounds(bounds&&bounds.points?bounds.points:bounds);if(!bounds.points.length)return this;
  var pad=(opt&&opt.padding)||[20,20],w=Math.max(50,(this.el.clientWidth||600)-pad[0]*2),h=Math.max(50,(this.el.clientHeight||400)-pad[1]*2),sw=bounds.getSouthWest(),ne=bounds.getNorthEast(),z=19;
  for(;z>=2;z--){var a=project(sw,z),b=project(ne,z);if(Math.abs(b.x-a.x)<=w&&Math.abs(a.y-b.y)<=h)break;}
  return this.setView(bounds.getCenter(),z);
};
Map.prototype.remove=function(){this._unbind();while(this.layers.length)this.removeLayer(this.layers[0]);this.el.innerHTML='';this.el.classList.remove('leaflet-container');this.events={};};
function TileLayer(url,opt){this.url=url;this.options=opt||{};}
TileLayer.prototype.addTo=function(map){map.tileLayer=this;if(this.options.attribution)map.attr.innerHTML=this.options.attribution;map._render();return this;};
function DivIcon(opt){this.options=opt||{};}
function Marker(latlng,opt){this.latlng=normLatLng(latlng);this.options=opt||{};this.popup='';this.el=null;this.popupEl=null;}
Marker.prototype.addTo=function(map){map.addLayer(this);return this;};
Marker.prototype._mount=function(){
  this.el=document.createElement('div');this.el.className='leaflet-marker';
  var icon=this.options.icon,size,anchor;
  if(icon&&icon.options){
    var opt=icon.options;size=opt.iconSize||[12,12];anchor=opt.iconAnchor||[size[0]/2,size[1]/2];
    this._popupAnchor=opt.popupAnchor||[0,0];
    this.el.className+=' '+(opt.className||'leaflet-div-icon');this.el.innerHTML=opt.html||'';
  }else{
    // La punta del pin esta en el centro inferior de su caja, sin traslaciones duplicadas.
    size=[34,34];anchor=[17,34];this._popupAnchor=[0,-34];
    var pin=document.createElement('div');pin.className='leaflet-marker-default';this.el.appendChild(pin);
  }
  this.el.style.width=size[0]+'px';this.el.style.height=size[1]+'px';
  this.el.style.marginLeft=(-anchor[0])+'px';this.el.style.marginTop=(-anchor[1])+'px';
  if(this.options.zIndexOffset)this.el.style.zIndex=String(1000+Number(this.options.zIndexOffset));
  var self=this;this.el.addEventListener('click',function(e){e.stopPropagation();self._togglePopup();});this.map.markerPane.appendChild(this.el);
};
Marker.prototype._togglePopup=function(){if(!this.popup)return;if(this.popupEl){this.popupEl.remove();this.popupEl=null;return;}this.popupEl=document.createElement('div');this.popupEl.className='leaflet-popup-lite';this.popupEl.textContent=this.popup;this.map.markerPane.appendChild(this.popupEl);this._render();};
Marker.prototype.bindPopup=function(text){this.popup=String(text||'');this.el&&this.el.setAttribute('title',this.popup);return this;};
Marker.prototype.setLatLng=function(ll){this.latlng=normLatLng(ll);this._render();return this;};
Marker.prototype._render=function(){if(!this.map||!this.el)return;var p=project(this.latlng,this.map.zoom),t=this.map._topLeft(),x=p.x-t.x,y=p.y-t.y;this.el.style.left=x+'px';this.el.style.top=y+'px';if(this.popupEl){this.popupEl.style.left=(x+this._popupAnchor[0])+'px';this.popupEl.style.top=(y+this._popupAnchor[1])+'px';}};
Marker.prototype._remove=function(){if(this.el)this.el.remove();if(this.popupEl)this.popupEl.remove();this.el=null;this.popupEl=null;};
function Polyline(points,opt){this.points=(points||[]).map(normLatLng);this.options=opt||{};this.svg=null;this.line=null;}
Polyline.prototype.addTo=function(map){map.addLayer(this);return this;};
Polyline.prototype._mount=function(){this.svg=document.createElementNS('http://www.w3.org/2000/svg','svg');this.line=document.createElementNS('http://www.w3.org/2000/svg','polyline');this.line.setAttribute('fill','none');this.line.setAttribute('stroke',this.options.color||'#d49a2a');this.line.setAttribute('stroke-width',this.options.weight||5);this.line.setAttribute('stroke-opacity',this.options.opacity==null?0.85:this.options.opacity);this.svg.appendChild(this.line);this.map.overlayPane.appendChild(this.svg);};
Polyline.prototype._render=function(){if(!this.map||!this.line)return;var t=this.map._topLeft(),z=this.map.zoom;var s=this.points.map(function(ll){var p=project(ll,z);return (p.x-t.x)+','+(p.y-t.y);}).join(' ');this.line.setAttribute('points',s);};
Polyline.prototype.getBounds=function(){return new Bounds(this.points);};
Polyline.prototype._remove=function(){if(this.svg)this.svg.remove();this.svg=null;this.line=null;};
function GeoJSON(data,opt){var coords=[];if(data&&data.type==='LineString')coords=(data.coordinates||[]).map(function(c){return [c[1],c[0]];});else if(data&&data.geometry&&data.geometry.type==='LineString')coords=(data.geometry.coordinates||[]).map(function(c){return [c[1],c[0]];});this.poly=new Polyline(coords,opt);}
GeoJSON.prototype.addTo=function(map){this.map=map;this.poly.addTo(map);return this;};
GeoJSON.prototype.getBounds=function(){return this.poly.getBounds();};
GeoJSON.prototype._remove=function(){if(this.map)this.map.removeLayer(this.poly);};
var L={
  map:function(id){return new Map(id);},
  tileLayer:function(url,opt){return new TileLayer(url,opt);},
  marker:function(ll,opt){return new Marker(ll,opt);},
  divIcon:function(opt){return new DivIcon(opt);},
  polyline:function(points,opt){return new Polyline(points,opt);},
  geoJSON:function(data,opt){return new GeoJSON(data,opt);},
  latLngBounds:function(points){return new Bounds(points);}
};
global.L=L;
})(window);
