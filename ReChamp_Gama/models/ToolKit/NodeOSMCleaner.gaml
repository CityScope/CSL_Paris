/***
* Name: ShapefileCleaner
* Author: Tri
* Description: 
* Tags: Tag1, Tag2, TagN
***/

model ShapefileCleaner

global {
	//LIGNES A MODIFIER EN FONCTION DES SHAPEFILES:
	// input file
	//output file
	// attributes_to_match
	// create road
	// attributs des routes
	// save road

	string intersections_file <- "../../includes/GIS/nodes_OSM_test.shp";
	string roads_file <- "../../includes/GIS/roads_OSM.shp";
	list<string> attributes_to_match <- ["lanes","name","other_tags"];
	
	list<rgb> color_list <- [#green, #purple, #cyan, #ivory, #yellow];

	file roads_shapefile <- file(roads_file);
	file intersections_shapefile <- file(intersections_file);
	geometry shape <- envelope(roads_file);
	

	int unmerged_count <- 0;
	
	init {
		create road from: roads_shapefile with: ["OBJECTID"::read("OBJECTID"),"lanes"::read("lanes"),"name"::read("name"),"highway"::read("highway"),"other_tags"::read("other_tags")];		
		create intersection from: intersections_shapefile with: [id_gis::int(read("id")), is_traffic_signal::(read("type") = "traffic_signals"),  is_crossing :: (string(read("crossing")) = "traffic_signals"), group :: int(read("group")), phase :: int(read("phase"))];	

//		do test_duplicates;
		do find_orphans;
//		save road to: output_file with: ["OBJECTID"::"OBJECTID", "lanes"::"lanes","name"::"name"] type: "shp"; // crs: "EPSG:4326"; le crs ne marche pas ??
//		write "Cleaning done, output saved to file: "+output_file;
//	
	
	}
	
	action test_duplicates{
		write "Searching duplicate intersections...";
		list<list<intersection>> duplicates <- [];
		loop i over: intersection{
			list<intersection> tmp <- (intersection - i -(duplicates accumulate (each))) where(each.location = i.location);
			if not empty(tmp) {duplicates << [i]+tmp;}
		}
		if length(duplicates) = 0 {
			write "No duplicated node found.";
		}else{
			write ""+length(duplicates)+" duplicated nodes found. List:";
			loop i from: 0 to: length(duplicates)-1{
				ask duplicates[i]{
					color <- color_list[min(i,4)];
				}
				write "intersections ["+(duplicates[i] collect int(each))+"]" color: color_list[min(i,4)];
			}
		}
	}
	
	action find_orphans{
		graph tmp <- as_driving_graph(road, intersection) use_cache false;
		intersection example <- first(intersection where (each.id_gis = 161));
		write "roads in for "+int(example)+" "+example.roads_in;
		write "roads out for "+int(example)+" "+example.roads_out;
		ask intersection {
			if (self.id_gis = 161) {
				list<point> rp <- remove_duplicates((road overlapping self) accumulate (each.shape.points));
				point cp <- rp closest_to self;
		//		if self.location != cp {
	//				write "int: "+self.id_gis+" "+self.location+"/"+cp;
					write "int: "+self.id_gis+" "+self.location;
					write (road overlapping self) ;
					list<road> r <-(road overlapping self);
					loop i from:0 to: length(r)-1{
						r[i].color <- color_list[i];
					}
					//write (road overlapping self) collect (each.shape.points);
					write self.location;
					write "1420: "+road[1420].shape.points;
					write "1421: "+road[1421].shape.points;
					write self.location in road[1420].shape.points;
					write self.location in road[1421].shape.points;
					//write road overlapping self;
			//	}
			}
			
		}
	}

		
	
	
	
	
//	action merge(new_road r1, new_road r2){// does not merge two edges if they don't have the same attributes, or are in opposit ways.
//	    if attributes_to_match accumulate(get(r1,each)) = attributes_to_match accumulate(get(r2,each)){
//			if last(r2.shape.points) = first(r1.shape.points){			
//				r2.shape <- polyline(first(length(r2.shape.points)-1,r2.shape.points)  + r1.shape.points);
//				vertices[last(r1.shape.points)] <- vertices[last(r1.shape.points)] - r1 + r2;
//				ask r1 {do die;}		
//			}else if last(r1.shape.points) = first(r2.shape.points){
//				r1.shape <- polyline(first(length(r1.shape.points)-1,r1.shape.points)  + r2.shape.points);
//				vertices[last(r2.shape.points)] <- vertices[last(r2.shape.points)] - r2 + r1;	
//				ask r2 {do die;}
//			}
//		}else{
//			write "Unmerged roads:";
//			write ""+r1.name+"-- lane numbers "+r1.lanes+", other_tags: "+r2.other_tags;
//			write ""+r2.name+"-- lane numbers "+r2.lanes+", other_tags: "+r2.other_tags+"\n";
//			unmerged_count <- unmerged_count + 1;
//		}
//	}
}




species road  skills: [skill_road]{

	string OBJECTID;
	string lanes;
	string name;
	string highway;
	string other_tags;
	
	rgb color <- #lightgrey;//rnd_color(255);
	
	aspect base{	
		draw shape color: color;
		loop p over: shape.points{
			draw circle(0.6) at: p color: #green;
		}
	}
}



species intersection  skills: [skill_road_node] {
	int phase;
	bool is_traffic_signal;
	bool is_crossing;
	int group;
	int id;
	int id_gis;
	
	rgb color <- #darkgrey;
	
	init{
		if id_gis = 161{
			color <- #yellow;
		}
	}
	
	aspect base{	
	//	draw circle(5) color: color wireframe: color = #darkgrey?true:false;
		draw circle(3) color: color wireframe: true;
	}
}


experiment clean type: gui {
	output {	
		display SIG background:#black {
			species road aspect:base;	
			species intersection aspect:base;						
		}
	}
}