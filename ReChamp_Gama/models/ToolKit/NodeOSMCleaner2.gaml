/***
* Name: ShapefileCleaner
* Author: Tri
* Description: 
* Tags: Tag1, Tag2, TagN
***/

model networkCleaner

global {
	//LIGNES A MODIFIER EN FONCTION DES SHAPEFILES:
	// input file
	//output file
	// attributes_to_match
	// create road
	// attributs des routes
	// save road
	bool clean_and_save <- false;

	string intersections_file <- "../../includes/GIS/nodes_OSM_test.shp";
	string roads_file <- "../../includes/GIS/roads_OSM.shp";
	string intersections_output_file <- "../../includes/GIS/nodes_OSM_test2.shp";
	string roads_output_file <- "../../includes/GIS/roads_OSM_test2.shp";
	list<string> attributes_to_match <- ["lanes","name","other_tags"];
	
	list<rgb> color_list <- [#green, #purple, #cyan, #ivory, #yellow];

	list<string> roads_attributes;
	list<string> intersections_attributes;

	file roads_shapefile <- file(roads_file);
	shape_file intersections_shapefile <- shape_file(intersections_file);
	geometry shape <- envelope(roads_file);
	
	list<string> excluded_attributes <- ["shape","id_gis","id","name","color"];
//	list<string> excluded_attributes <- ["shape","color"];

//	int unmerged_count <- 0;
	
	init {
		create road from: roads_shapefile with:  [
			lanes::int(read("lanes")),
			oneway::string(read("oneway")), 
			tunnel::string(read("tunnel")),
			pro_lanes::int(read("pro_lanes")), 
			pro_tunnel::string(read("pro_tunnel")),
			sideoffset::int(read("sideoffset")),
			p_before::string(read("p_before")),
			p_after::string(read("p_after")), 
			maxspeed::float(read("maxspeed")),
			bus_lane::int(read("bus_lane")),
			bike_lane::int(read("bike_lane")),
			bike_l_aft::int(read("bike_l_aft"))
		];
		
	loop geom over: intersections_shapefile.contents {
		create intersection with:(shape:geom, attributes_map:geom.attributes) {
		}
	}
	

//	intersections_attributes <- intersections_shapefile.attributes - 'the_geom';
//		write intersections_attributes;
//		matrix data <- matrix(intersections_shapefile);
//		write data column_at 0;
		
		
//		loop i over: intersections_shapefile{
//			write i;
//			write attributes(i);
//		}
//		loop i over: intersections_shapefile{
//			write i;
//			write attributes(i);
//		}
		
	//	write attributes(intersections_shapefile[1]);
//		create intersection from: intersections_shapefile with: [
//			type::string(read("attributes"))
////			type::string(read("type")), 
////			crossing::string(read("crossing")), 
////			group :: int(read("group")), 
////			phase :: int(read("phase"))
//		];	

//		
//		do find_orphan_roads;
//		do test_duplicate_intersections;
//		do find_orphan_intersections;

		if clean_and_save{
			write "Cleaning done, output saved to file: "+roads_output_file+"/"+intersections_output_file;
		}
		save road to: roads_output_file attributes: [
			"lanes"::lanes,
			"oneway"::oneway,
			"tunnel"::tunnel,
			"pro_lanes"::pro_lanes,
			"pro_tunnel"::pro_tunnel,
			"sideoffset"::sideoffset,
			"p_before"::p_before,
			"p_after"::p_after,
			"maxspeed"::maxspeed,
			"bus_lane"::bus_lane,
			"bike_lane"::bike_lane,
			"bike_l_aft"::bike_l_aft
		] type: "shp"; 
	
//		save intersection to: intersections_output_file attributes: [
//			"type"::type,
//			"crossing"::crossing,
//			"group"::group,
//			"phase"::phase
//		] type: "shp"; 
	}
	
	action test_duplicate_intersections{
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
				if clean_and_save{
					write "intersections "+(duplicates[i] collect int(each)) color: color_list[min(i,4)];
					do merge_duplicate_intersections(duplicates[i]);
				} else{
					write "intersections "+(duplicates[i] collect int(each)) color: color_list[min(i,4)];					
				}
			}
		}
	}
	
	action find_orphan_roads{
		write "Looking for orphan roads (every road should have an intersection at both extremities";
		list<road> orphan_roads <- road where (length(intersection overlapping each)<length(remove_duplicates(each.extremities())));
		if length(orphan_roads)=0{
			write "No orphan road found.";
		}else{
			write "Found "+length(orphan_roads)+" orphan roads: "+(orphan_roads collect(int(each)));
			if clean_and_save {write "Fixing the issue by adding intersections...";}
			loop r over: orphan_roads{
//				write 'r '+int(r)+' '+length(intersection overlapping r);
				r.color <- #orange;
				r.thickness <- 1.0;
				if clean_and_save{
					loop e over: r.extremities() - (intersection collect each.location) {//loop over orphan extremities 
						create intersection{
							location <- e.location;
						}
					}
				}
			}
		}
	}
	
	action find_orphan_intersections{
		graph tmp <- as_driving_graph(road, intersection) use_cache false;
//		intersection example <- first(intersection where (each.id_gis = 161));
//		write "roads in for "+int(example)+" "+example.roads_in;
//		write "roads out for "+int(example)+" "+example.roads_out;
		ask intersection {
			if length(roads_in)+length(roads_out) = 0{
				write "Intersection "+int(self)+" is not connected to any road.";
				if clean_and_save{
					do die;
				}
			}
//			list<point> rp <- remove_duplicates((road overlapping self) accumulate (each.shape.points));
//			point cp <- rp closest_to self;
//			write "int: "+int(self)+" "+self.location;
//			write (road overlapping self) ;
//			list<road> r <-(road overlapping self);
//			loop i from:0 to: length(r)-1{
//				r[i].color <- color_list[i];		
		}
	}
	
	action merge_duplicate_intersections(list<intersection> L){
		list<string> att <- attributes(first(L)).keys-excluded_attributes;
		list<bool> same_values <- [];
		loop a over: att{
			same_values << length(remove_duplicates(L collect attributes(each)[a]))=1;
		}
//		write same_values;
//		write "truc 1: "+ all_indexes_of(same_values,true);
//		list<int> truc2 <- all_indexes_of(same_values,true);
//		write "truc 2:"+truc2;
		if length(all_indexes_of(same_values,false)) > 0{
			write "Cannot remove duplicates from "+L+" because there are the following conflicting attributes: ";
//			write all_indexes_of(same_values,false); 
	//		list<int> truc <- all_indexes_of(same_values,true); 
			write (all_indexes_of(same_values,false)) collect (att[each]);
		}else{
			ask L - first(L){
				do die;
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

	int lanes;
	string oneway;
	string tunnel;
	int pro_lanes; 
	string pro_tunnel;
	int sideoffset;
	string p_before;
	string p_after;
	float maxspeed;
	int bus_lane;
	int bike_lane;
	int bike_l_aft;
	
	float thickness <- 0.5;	
	rgb color <- #lightgrey;//rnd_color(255);
	
//	init{
//		if p_before = nil{
//			write "Road "+int(self)+" has no value for attribute 'p_before'.";
//			if clean_and_save{
//				write "Replacing with 1.";
//				p_before <- "1";			
//			}
//		}
//		if p_after = nil{
//			write "Road "+int(self)+" has no value for attribute 'p_after'.";
//			if clean_and_save{
//				write "Replacing with 1.";
//				p_after <- "1";
//			}
//		}
//		if maxspeed = 0{
//			write "Road "+int(self)+" has no value for attribute 'maxspeed'.";
//			if clean_and_save{
//				maxspeed <- 90.0;
//			}		
//		}
//	}
	
	list<point> extremities{
		return [first(shape.points),last(shape.points)];
	}
	
	aspect base{	
		draw shape+thickness  color: color ;
		loop p over: shape.points{
			draw circle(thickness*1.5) at: p color: #green;
		}
	}
}



species intersection  skills: [skill_road_node] {
//	string type;
//	string crossing;
//	int group;
//	int phase;
//	int id;
	map attributes_map;
	rgb color <- #darkgrey;
	
	init{
		write attributes_map;
	}
	
	aspect base{	
		draw circle(3) color: color wireframe: color = #darkgrey?true:false;
	}
}


experiment clean type: gui {
	text "Chose 'save to file' and rerun the model to save the results in output files." category: "Save to files";
	parameter "Save to file" var: clean_and_save category: "Save to files";
	parameter "Road shapefile" var: roads_output_file  category: "Save to files";
	parameter "Intersection shapefile" var: intersections_output_file  category: "Save to files";
	
	output {	
		display SIG background:#black {
			species road aspect:base;	
			species intersection aspect:base;						
		}
	}
}