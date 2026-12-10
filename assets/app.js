const demoHotels = [
{id:1,name:"The Azure Grand",location:"Bengaluru, Karnataka",category:"Luxury",rating:4.8,price:4200,discount:20,description:"A refined city escape with elegant rooms, a rooftop pool, fine dining and thoughtful service. Perfect for business and leisure stays.",image:"https://images.unsplash.com/photo-1566073771259-6a8506099945?w=900",images:["https://images.unsplash.com/photo-1566073771259-6a8506099945?w=1000","https://images.unsplash.com/photo-1571896349842-33c89424de2d?w=800","https://images.unsplash.com/photo-1582719508461-905c673771fd?w=800"],amenities:["Free Wi-Fi","Swimming pool","Breakfast","Fitness centre","Airport shuttle"],rooms:[{name:"1 Bedroom",price:4200},{name:"2 Bedroom",price:6500},{name:"3 Bedroom",price:8900},{name:"4 Bedroom Suite",price:11500}]},
{id:2,name:"Palm Cove Resort",location:"Goa, India",category:"Resort",rating:4.7,price:5800,discount:15,description:"A relaxed coastal resort with tropical gardens, spacious rooms and easy access to the beach.",image:"https://images.unsplash.com/photo-1571896349842-33c89424de2d?w=900",images:["https://images.unsplash.com/photo-1571896349842-33c89424de2d?w=1000","https://images.unsplash.com/photo-1578774204375-826dc5d996ed?w=800","https://images.unsplash.com/photo-1540541338287-41700207dee6?w=800"],amenities:["Beach access","Pool","Restaurant","Free Wi-Fi","Spa"],rooms:[{name:"1 Bedroom",price:5800},{name:"2 Bedroom",price:8200},{name:"3 Bedroom",price:10900},{name:"4 Bedroom Villa",price:14500}]},
{id:3,name:"The Fern Residency",location:"Mysuru, Karnataka",category:"Business",rating:4.4,price:2900,discount:10,description:"Comfortable contemporary accommodation with convenient business facilities and warm hospitality.",image:"https://images.unsplash.com/photo-1564501049412-61c2a3083791?w=900",images:["https://images.unsplash.com/photo-1564501049412-61c2a3083791?w=1000","https://images.unsplash.com/photo-1590490360182-c33d57733427?w=800","https://images.unsplash.com/photo-1566665797739-1674de7a421a?w=800"],amenities:["Conference rooms","Free Wi-Fi","Restaurant","Parking"],rooms:[{name:"1 Bedroom",price:2900},{name:"2 Bedroom",price:4500},{name:"3 Bedroom",price:6200},{name:"4 Bedroom",price:7900}]},
{id:4,name:"Mountain Mist Retreat",location:"Ooty, Tamil Nadu",category:"Nature",rating:4.9,price:5100,discount:25,description:"A peaceful hillside hideaway with scenic views, cosy interiors and memorable sunrise experiences.",image:"https://images.unsplash.com/photo-1511895426328-dc8714191300?w=900",images:["https://images.unsplash.com/photo-1511895426328-dc8714191300?w=1000","https://images.unsplash.com/photo-1445019980597-93fa8acb246c?w=800","https://images.unsplash.com/photo-1542314831-068cd1dbfeeb?w=800"],amenities:["Mountain views","Restaurant","Bonfire","Free Wi-Fi"],rooms:[{name:"1 Bedroom",price:5100},{name:"2 Bedroom",price:7400},{name:"3 Bedroom",price:9800},{name:"4 Bedroom Cottage",price:12700}]},
{id:5,name:"Urban Nest Suites",location:"Hyderabad, Telangana",category:"Budget",rating:4.3,price:1800,discount:12,description:"Smart, affordable suites designed for a convenient and comfortable city stay.",image:"https://images.unsplash.com/photo-1590490360182-c33d57733427?w=900",images:["https://images.unsplash.com/photo-1590490360182-c33d57733427?w=1000","https://images.unsplash.com/photo-1611892440504-42a792e24d32?w=800","https://images.unsplash.com/photo-1566665797739-1674de7a421a?w=800"],amenities:["Free Wi-Fi","Air conditioning","Parking","Breakfast"],rooms:[{name:"1 Bedroom",price:1800},{name:"2 Bedroom",price:2900},{name:"3 Bedroom",price:3900},{name:"4 Bedroom",price:5200}]},
{id:6,name:"Coral Bay Palace",location:"Kochi, Kerala",category:"Luxury",rating:4.6,price:4600,discount:18,description:"A waterfront stay blending modern comfort with Kerala-inspired hospitality and cuisine.",image:"https://images.unsplash.com/photo-1582719508461-905c673771fd?w=900",images:["https://images.unsplash.com/photo-1582719508461-905c673771fd?w=1000","https://images.unsplash.com/photo-1578683010236-d716f9a3f461?w=800","https://images.unsplash.com/photo-1578774204375-826dc5d996ed?w=800"],amenities:["Waterfront view","Pool","Restaurant","Spa"],rooms:[{name:"1 Bedroom",price:4600},{name:"2 Bedroom",price:6900},{name:"3 Bedroom",price:9300},{name:"4 Bedroom Suite",price:12200}]}
];
let supabaseClient=null;
async function initSupabase(){
 if(window.SUPABASE_URL&&window.SUPABASE_ANON_KEY&&!window.SUPABASE_URL.includes("YOUR_")&&window.supabase){
  supabaseClient=window.supabase.createClient(window.SUPABASE_URL,window.SUPABASE_ANON_KEY);
  const {data:{session}}=await supabaseClient.auth.getSession();
  if(session?.user){
   const {data:profile}=await supabaseClient.from("profiles").select("full_name,role").eq("id",session.user.id).maybeSingle();
   localStorage.setItem("stayease_user",JSON.stringify({id:session.user.id,email:session.user.email,name:profile?.full_name||session.user.user_metadata?.full_name||session.user.email.split("@")[0],role:profile?.role||"customer"}));
  }else localStorage.removeItem("stayease_user");
 }
}
function money(n){return "₹"+Number(n).toLocaleString("en-IN")}
function toast(msg){const el=document.querySelector("#toast");if(el){el.textContent=msg;el.classList.add("show");setTimeout(()=>el.classList.remove("show"),2800)}}
function currentUser(){try{return JSON.parse(localStorage.getItem("stayease_user")||"null")}catch{return null}}
function setUser(u){if(u)localStorage.setItem("stayease_user",JSON.stringify(u));else localStorage.removeItem("stayease_user");renderNav()}
async function renderNav(){
 let user=currentUser(),role=user?.role||"customer";
 if(supabaseClient){
  const {data:{user:authUser}}=await supabaseClient.auth.getUser();
  if(authUser){
   const {data:profile}=await supabaseClient.from("profiles").select("full_name,role").eq("id",authUser.id).maybeSingle();
   role=profile?.role||"customer";
   user={id:authUser.id,email:authUser.email,name:profile?.full_name||authUser.user_metadata?.full_name||authUser.email.split("@")[0],role};
   localStorage.setItem("stayease_user",JSON.stringify(user));
  }else{user=null;localStorage.removeItem("stayease_user");}
 }
 document.querySelectorAll("[data-auth-area]").forEach(el=>{
  const roleLink=user&&(role==="admin"||role==="hotel_owner")?`<a class="btn secondary small" href="owner.html">${role==="admin"?"Admin dashboard":"Owner dashboard"}</a>`:"";
  el.innerHTML=user?`${roleLink}<a class="btn secondary small" href="settings.html">Hi, ${escapeHtml(user.name||user.email.split("@")[0])}</a><button class="btn small" onclick="signOut()">Sign out</button>`:`<a class="btn secondary small" href="auth.html">Sign in</a><a class="btn small" href="auth.html?mode=signup">Sign up</a>`;
 });
}
function escapeHtml(s){return String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]))}
async function signOut(){if(supabaseClient)await supabaseClient.auth.signOut();setUser(null);toast("You have signed out.");setTimeout(()=>location.href="index.html",300)}
function hotelById(id){return demoHotels.find(h=>h.id===Number(id))||demoHotels[0]}
function hotelCard(h){const pct=Math.max(0,Math.min(80,Number(h.discount||0)));const displayPrice=Math.round(Number(h.price||0)*(1-pct/100));return `<article class="hotel-card"><a href="hotel.html?id=${encodeURIComponent(h.id)}"><img src="${escapeHtml(h.image)}" alt="${escapeHtml(h.name)}"></a><div class="card-body">${pct?`<span class="tag offer-tag">${pct}% OFF</span>`:''}<span class="tag">${escapeHtml(h.category)}</span><div class="card-title">${escapeHtml(h.name)}</div><div class="muted">⌖ ${escapeHtml(h.location)}</div><div class="rating" style="margin-top:10px">★ ${Number(h.rating||0).toFixed(1)} <span class="muted">· Guest rating</span></div><div class="card-bottom"><div><div class="price">${money(displayPrice)}</div><small class="muted">per night ${pct?`· <s>${money(h.price)}</s> · Save ${pct}%`:''}</small></div><a class="btn small" href="hotel.html?id=${encodeURIComponent(h.id)}">View hotel</a></div></div></article>`}
function renderCards(target,items){const el=document.querySelector(target);if(el)el.innerHTML=items.map(hotelCard).join("")}
function searchHotels(){const q=document.querySelector("#destination")?.value||"";const params=new URLSearchParams();if(q)params.set("q",q);const checkin=document.querySelector("#checkin")?.value;if(checkin)params.set("checkin",checkin);const checkout=document.querySelector("#checkout")?.value;if(checkout)params.set("checkout",checkout);location.href="hotels.html?"+params.toString()}
function renderSettings(){const u=currentUser();if(!u){location.href="auth.html";return}const name=document.querySelector("#profile-name"),email=document.querySelector("#profile-email");if(name)name.value=u.name||"";if(email)email.value=u.email||"";document.querySelector("#profile-form")?.addEventListener("submit",e=>{e.preventDefault();u.name=name.value;setUser(u);toast("Profile updated.")})}
async function handleAuth(){
 const form=document.querySelector("#auth-form");if(!form)return;
 const params=new URLSearchParams(location.search),signup=params.get("mode")==="signup";
 document.querySelector("#auth-title").textContent=signup?"Create your account":"Welcome back";
 document.querySelector("#auth-subtitle").textContent=signup?"Start planning your next stay.":"Sign in to manage your reservations.";
 document.querySelector("#name-wrap").style.display=signup?"block":"none";
 const roleWrap=document.querySelector('#role-wrap');if(roleWrap)roleWrap.style.display=signup?'block':'none';
 document.querySelector("#auth-switch").innerHTML=signup?'Already have an account? <a href="auth.html">Sign in</a>':'New to StayEase? <a href="auth.html?mode=signup">Create an account</a>';
 form.addEventListener("submit",async e=>{
  e.preventDefault();
  const email=document.querySelector("#email").value.trim(),password=document.querySelector("#password").value,name=document.querySelector("#name").value.trim();
  if(!supabaseClient){toast("Supabase is not configured. Add your project URL and anon key in assets/config.js.");return;}
  const result=signup
   ?await supabaseClient.auth.signUp({email,password,options:{data:{full_name:name,requested_role:"customer"}}})
   :await supabaseClient.auth.signInWithPassword({email,password});
  if(result.error){toast(result.error.message);return;}
  const authUser=result.data.user;
  if(!authUser){toast("Check your email to confirm your account, then sign in.");return;}
  let {data:profile,error:profileError}=await supabaseClient.from("profiles").select("id,full_name,role,staycoins").eq("id",authUser.id).maybeSingle();
  if(profileError){toast("Could not load account permissions: "+profileError.message);return;}
  if(!profile&&signup){
   const created=await supabaseClient.from("profiles").insert({id:authUser.id,full_name:name,role:"customer",requested_role:"customer"}).select().single();
   if(created.error){toast("Account created, but profile setup failed: "+created.error.message);return;}
   profile=created.data;
  }
  if(!profile){toast("Your Supabase profile is missing. Run the profile repair SQL, then sign in again.");return;}
  setUser({id:authUser.id,email:authUser.email,name:profile.full_name||authUser.user_metadata?.full_name||email.split("@")[0],role:profile.role});
  toast(signup?"Account created.":"Signed in successfully.");
  const destination=params.get("next")||(profile.role==="admin"||profile.role==="hotel_owner"?"owner.html":"index.html");
  setTimeout(()=>location.href=destination,500);
 });
}
async function renderHomeHotels() {
    let hotels = demoHotels.slice(0, 3);

    if (supabaseClient) {
        const { data, error } = await supabaseClient
            .from("hotels")
            .select(`
                id,
                name,
                location,
                category,
                description,
                image_url,
                rating,
                room_types(name, price_per_night)
            `)
            .eq("published", true);

        if (!error && data?.length) {
            hotels = data
                .filter(h => h.room_types?.length)
                .map(h => ({
                    id: h.id,
                    name: h.name,
                    location: h.location,
                    category: h.category,
                    rating: Number(h.rating || 0),
                    price: Math.min(
                        ...h.room_types.map(r => Number(r.price_per_night))
                    ),
                    discount: 0,
                    image: h.image_url ||
                        "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=900"
                }));
        } else if (error) {
            console.error("Homepage hotel loading error:", error);
        }
    }

    renderCards("#featured-hotels", hotels);
}
document.addEventListener("DOMContentLoaded",async()=>{await initSupabase();await renderNav();const page=document.body.dataset.page;if(page==="home")await renderHomeHotels();if(page==="hotels")await renderHotelsPage();if(page==="hotel")await renderHotelDetail();if(page==="bookings")await renderBookings();if(page==="settings")renderSettings();if(page==="auth")handleAuth();if(page==="community")await renderCommunity();if(page==="owner"){if(supabaseClient)await renderOwnerDashboard();else document.querySelector("#owner-access-note").textContent="Configure Supabase to use the Hotel Owner Dashboard.";}});

// --- StayEase Community, live chat and StayCoins ---
const prohibitedTerms = /\b(fuck|shit|bitch|asshole|bastard|cunt)\b/i;
function fmtTime(value){return new Date(value).toLocaleString([], {dateStyle:'medium',timeStyle:'short'});}
async function renderCommunity(){
 const user=currentUser(), feed=document.querySelector('#community-feed'), form=document.querySelector('#community-form');
 if(!feed||!form)return;
 if(!user){document.querySelector('#community-login').hidden=false;form.hidden=true;feed.innerHTML='<div class="empty">Sign in to view and join the community.</div>';return;}
 if(!supabaseClient){feed.innerHTML='<div class="empty">Connect Supabase to enable secure community chat, realtime updates and StayCoins. Demo/local messages are intentionally disabled.</div>';form.hidden=true;return;}
 const {data:{user:authUser}}=await supabaseClient.auth.getUser();
 if(!authUser){document.querySelector('#community-login').hidden=false;form.hidden=true;feed.innerHTML='<div class="empty">Your StayEase sign-in session is not connected to Supabase. Please sign out and sign in again.</div>';return;}
 const {data:profile,error:profileError}=await supabaseClient.from('profiles').select('id,full_name,role,staycoins').eq('id',authUser.id).single();
 if(profileError||!profile){form.hidden=true;feed.innerHTML=`<div class="empty">Your StayEase profile could not be loaded: ${escapeHtml(profileError?.message||'profile row missing')}. Check that the profiles trigger and SELECT policy are installed, then sign out and sign in again.</div>`;return;}
 if(profile.role==='admin'){} else if(!['customer','hotel_owner'].includes(profile.role)){feed.innerHTML='<div class="empty">Your account does not have community access.</div>';form.hidden=true;return;}
 document.querySelector('#coin-balance').textContent=profile.staycoins;
 async function loadMessages(){const {data,error}=await supabaseClient.from('community_messages').select('id,user_id,body,status,reply_to_id,created_at').eq('status','visible').order('created_at',{ascending:true}).limit(200);if(error){feed.innerHTML=`<div class="empty">Could not load messages: ${escapeHtml(error.message)}</div>`;return;}const ids=[...new Set((data||[]).map(m=>m.user_id))];const {data:members}=ids.length?await supabaseClient.from('community_profiles').select('id,full_name,role').in('id',ids):{data:[]};const memberMap=new Map((members||[]).map(p=>[p.id,p]));feed.innerHTML=data.length?data.map(m=>{const member=memberMap.get(m.user_id)||{};return `<article class="chat-message ${m.user_id===authUser.id?'own':''}"><div class="chat-message-top"><strong>${escapeHtml(member.full_name||'StayEase member')}</strong><span class="role-label">${member.role==='hotel_owner'?'Hotel Owner':member.role==='admin'?'Moderator':'Traveller'}</span><time>${fmtTime(m.created_at)}</time></div>${m.reply_to_id?'<div class="reply-context">↳ Replying to an earlier message</div>':''}<p>${escapeHtml(m.body)}</p><button class="report-link" onclick="setCommunityReply('${m.id}')">Reply</button>${m.user_id!==authUser.id?`<button class="report-link" onclick="reportCommunityMessage('${m.id}')">Report message</button>`:''}</article>`}).join(''):'<div class="empty">No messages yet. Start the conversation and help the community!</div>';feed.scrollTop=feed.scrollHeight;}
 await loadMessages();if(profile.role==='admin')await renderModerationQueue();
 let replyTo=null;const channel=supabaseClient.channel('stayease-community-live').on('postgres_changes',{event:'*',schema:'public',table:'community_messages'},()=>loadMessages()).subscribe(status=>{if(status==='CHANNEL_ERROR'||status==='TIMED_OUT')toast('Live updates could not connect. Check that community_messages is enabled in Supabase Realtime.');});
 window.addEventListener('beforeunload',()=>supabaseClient.removeChannel(channel),{once:true});window.setCommunityReply=id=>{replyTo=id;const area=document.querySelector('#community-message');area.placeholder='Replying to a community message…';area.focus();};
 const textarea=document.querySelector('#community-message');textarea.addEventListener('input',()=>document.querySelector('#message-count').textContent=`${textarea.value.length} / 1500`);
 form.onsubmit=async e=>{e.preventDefault();const body=textarea.value.trim();if(!body)return;let confirmLanguage=false;if(prohibitedTerms.test(body)){if(!window.confirm('Language warning: this message may contain prohibited or abusive language. Please revise it. If you believe it is necessary context, confirm that you understand the community rules; it will be flagged for moderator review.'))return;confirmLanguage=true;}
 const btn=form.querySelector('button[type=submit]');btn.disabled=true;const {error}=await supabaseClient.rpc('send_community_message',{p_body:body,p_confirm_language:confirmLanguage,p_reply_to:replyTo});btn.disabled=false;if(error&&error.message.includes('LANGUAGE_WARNING')){const ok=window.confirm('Language warning: this message may contain prohibited language. Send it for moderator review anyway?');if(ok){const retry=await supabaseClient.rpc('send_community_message',{p_body:body,p_confirm_language:true,p_reply_to:replyTo});if(retry.error){toast(retry.error.message);return;}}else{toast('Please revise your message.');return;}}else if(error){toast(error.message);return;}textarea.value='';replyTo=null;textarea.placeholder='Share a travel tip or ask the community…';document.querySelector('#message-count').textContent='0 / 1500';const {data:p}=await supabaseClient.from('profiles').select('staycoins').eq('id',authUser.id).single();if(p)document.querySelector('#coin-balance').textContent=p.staycoins;await loadMessages();};
}
async function renderModerationQueue(){const panel=document.querySelector('#community-moderation'),root=document.querySelector('#moderation-queue');if(!panel||!root)return;panel.hidden=false;const {data,error}=await supabaseClient.from('community_messages').select('id,body,user_id,status,flagged_reason,created_at').eq('status','flagged').order('created_at',{ascending:false}).limit(50);if(error){root.textContent=error.message;return;}root.innerHTML=data.length?data.map(r=>`<article class="review"><strong>Flagged message</strong><p>${escapeHtml(r.body)}</p><small class="muted">Reason: ${escapeHtml(r.flagged_reason||'Community report')}</small><div class="moderation-actions"><button class="btn small" onclick="moderateMessage('${r.id}','delete')">Remove message</button><button class="btn secondary small" onclick="moderateMessage('${r.id}','restore')">Restore</button><button class="btn secondary small" onclick="moderateUser('${r.user_id}','suspend')">Suspend user</button><button class="btn secondary small" onclick="moderateUser('${r.user_id}','ban')">Ban user</button></div></article>`).join(''):'<p class="muted">No flagged messages.</p>';}
async function moderateMessage(id,action){const {error}=await supabaseClient.rpc('moderate_community_message',{p_message_id:id,p_action:action,p_user_id:null,p_suspend_until:null});toast(error?error.message:'Moderation action saved.');if(!error)location.reload();}
async function moderateUser(id,action){if(!id)return;let until=null;if(action==='suspend'){const raw=prompt('Suspend for how many hours?','24');if(raw===null)return;const hours=Math.max(1,Math.min(8760,Number(raw)||24));until=new Date(Date.now()+hours*3600000).toISOString();}if(!confirm(`Confirm ${action} for this user?`))return;const {error}=await supabaseClient.rpc('moderate_community_message',{p_message_id:'00000000-0000-0000-0000-000000000000',p_action:action,p_user_id:id,p_suspend_until:until});toast(error?error.message:'User moderation updated.');if(!error)location.reload();}
async function reportCommunityMessage(id){const reason=prompt('Why are you reporting this message?');if(reason===null)return;const {error}=await supabaseClient.rpc('report_community_message',{p_message_id:id,p_reason:reason||'Other'});toast(error?error.message:'Thanks. The message has been sent for moderator review.');}

// --- Smart amenity search: synonyms + database-record matching ---
const amenityAliases={
 'Pets Allowed':['pets','pet-friendly','pet friendly','dogs allowed','cats allowed','dog friendly'],
 'Queen-Sized Bed':['queen bed','queen-sized bed','queen mattress'],
 'King-Sized Bed':['king bed','king-sized bed','king mattress'],
 'Swimming Pool':['swimming','pool','swimming pools'],
 'Spa':['wellness centre','wellness center','massage facilities','massage'],
 'Gym':['work out','workout','fitness centre','fitness center','exercise'],
 'Free Wi-Fi':['free internet','internet','wifi','wi-fi','wireless internet'],
 'Free Breakfast':['breakfast included','complimentary breakfast'],
 'Airport Shuttle':['airport transport','airport transfer','airport pickup','shuttle'],
 'Parking':['car park','free parking'], 'Sea View':['sea-facing','ocean view','beach view'],
 'Mountain View':['mountain views','hill view'], 'Family Friendly':['family hotel','kids friendly'],
 'Restaurant':['dining'], 'Room Service':['in-room dining'], 'Air Conditioning':['aircon','ac'],
 'Wheelchair Accessible':['wheelchair access','accessible'], 'Beach Access':['beach','beachfront','beach access'], 'Waterfront View':['waterfront','backwater view'], 'Bonfire':['campfire','fire pit'], 'Conference Rooms':['meeting room','conference facilities']
};
function extractAmenities(text){const q=(text||'').toLowerCase();return Object.entries(amenityAliases).filter(([name,aliases])=>[name.toLowerCase(),...aliases].some(term=>q.includes(term))).map(([name])=>name);}
function renderSmartTagControls(){const bar=document.querySelector('#smart-tags');if(!bar)return;bar.innerHTML=`<div class="tag-suggestions" id="tag-suggestions"></div><div class="selected-tags" id="selected-tags"></div>`;}
async function renderHotelsPage(){
 const params=new URLSearchParams(location.search),search=document.querySelector('#hotel-search'),cat=document.querySelector('#category-filter'),sort=document.querySelector('#sort-filter'),offerFilter=document.querySelector('#offer-filter');
 if(search)search.value=params.get('q')||'';if(cat&&params.get('category'))cat.value=params.get('category');if(offerFilter)offerFilter.value=params.get('offers')==='1'?'offers':'all';
 const toolbar=document.querySelector('.toolbar');if(toolbar&&!document.querySelector('#smart-tags')){const wrap=document.createElement('div');wrap.id='smart-tags';wrap.className='smart-tag-area';toolbar.after(wrap);renderSmartTagControls();}
 let hotels=demoHotels.map(h=>({...h,tags:h.amenities||[]}));
 if(supabaseClient){const {data,error}=await supabaseClient.from('hotels').select('id,name,location,category,description,image_url,rating,promo_discount_percent,room_types(price_per_night,name),hotel_amenities(amenity_catalog(name,synonyms))').eq('published',true);if(error){hotels=[];toast('Hotel catalogue could not be loaded: '+error.message);}else hotels=(data||[]).map(h=>({id:h.id,name:h.name,location:h.location,category:h.category,description:h.description||'',rating:Number(h.rating||0),price:((h.room_types||[]).map(r=>Number(r.price_per_night)).filter(Number.isFinite).sort((a,b)=>a-b)[0])||0,discount:Number(h.promo_discount_percent||0),image:h.image_url||'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=900',images:[h.image_url||'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=900'],amenities:(h.hotel_amenities||[]).map(x=>x.amenity_catalog?.name).filter(Boolean),tags:(h.hotel_amenities||[]).map(x=>x.amenity_catalog?.name).filter(Boolean),rooms:(h.room_types||[]).map(r=>({name:r.name,price:Number(r.price_per_night)}))}));}
 const selected=new Set(extractAmenities(search?.value||''));
 function render(){const term=(search?.value||'').toLowerCase(),category=cat?.value||'',sortBy=sort?.value||'recommended',offerOnly=offerFilter?.value==='offers';const suggestions=extractAmenities(term);const sugg=document.querySelector('#tag-suggestions');if(sugg)sugg.innerHTML=suggestions.map(t=>`<button class="suggestion-chip ${selected.has(t)?'selected':''}" data-tag="${escapeHtml(t)}">+ ${escapeHtml(t)}</button>`).join('');const chosen=document.querySelector('#selected-tags');if(chosen)chosen.innerHTML=[...selected].map(t=>`<button class="selected-chip" data-remove="${escapeHtml(t)}">${escapeHtml(t)} ×</button>`).join('')+(selected.size?'<button class="clear-tags" id="clear-tags">Clear tags</button>':'');
 let results=hotels.map(h=>{const hay=(h.name+' '+h.location+' '+h.category+' '+h.description+' '+(h.tags||[]).join(' ')).toLowerCase();const matched=[...selected].filter(t=>(h.tags||[]).some(x=>x.toLowerCase()===t.toLowerCase())||hay.includes(t.toLowerCase()));const textTerms=term.split(/\s+/).filter(w=>w.length>2&&!['hotel','with','that','near','want','find','the','and','for'].includes(w));const textMatch=textTerms.filter(w=>hay.includes(w)).length;return {...h,matchedCount:matched.length,score:matched.length*10+textMatch};}).filter(h=>(!category||h.category===category)&&(!offerOnly||Number(h.discount||0)>0)&&([...selected].length===0||h.matchedCount>0||h.score>0)&&(!term||h.score>0));
 if(selected.size)results.sort((a,b)=>b.matchedCount-a.matchedCount||b.score-a.score);if(sortBy==='price-low')results.sort((a,b)=>(a.price*(1-Number(a.discount||0)/100))-(b.price*(1-Number(b.discount||0)/100)));if(sortBy==='price-high')results.sort((a,b)=>(b.price*(1-Number(b.discount||0)/100))-(a.price*(1-Number(a.discount||0)/100)));if(sortBy==='rating')results.sort((a,b)=>b.rating-a.rating);
 const root=document.querySelector('#hotel-results');if(root)root.innerHTML=results.length?results.map(h=>hotelCard(h)+((selected.size&&h.matchedCount<selected.size)?`<p class="partial-match">Partial match: ${h.matchedCount} of ${selected.size} selected amenities.</p>`:'')).join(''):'<div class="empty">No hotels match those recorded details. Try removing a tag or changing your search.</div>';const count=document.querySelector('#result-count');if(count)count.textContent=`${results.length} hotels found${offerOnly?' · promotional offers':''}${selected.size?` · ${selected.size} amenity filter(s) selected`:''}`;
 }
 document.querySelector('#tag-suggestions')?.addEventListener('click',e=>{const b=e.target.closest('[data-tag]');if(b){selected.add(b.dataset.tag);render();}});document.querySelector('#selected-tags')?.addEventListener('click',e=>{const r=e.target.closest('[data-remove]');if(r){selected.delete(r.dataset.remove);render();}if(e.target.id==='clear-tags'){selected.clear();render();}});['input','change'].forEach(ev=>{search?.addEventListener(ev,()=>{extractAmenities(search.value).forEach(t=>selected.add(t));render();});cat?.addEventListener(ev,render);sort?.addEventListener(ev,render);offerFilter?.addEventListener(ev,render);});render();
}

// --- Owner dashboard and amenity management ---



// Database-backed hotel detail/booking path for published Supabase properties.
async function renderHotelDetail(){
 const id=new URLSearchParams(location.search).get('id'),root=document.querySelector('#hotel-detail');if(!root)return;
 if(!supabaseClient||!id||!isUuid(id)){window.currentHotelDb=null;const h=hotelById(id||1);return renderDemoHotelDetail(h);}
 const {data:h,error}=await supabaseClient.from('hotels').select('id,name,location,category,description,image_url,rating,promo_discount_percent,room_types(id,name,bedrooms,price_per_night),hotel_amenities(amenity_catalog(name))').eq('id',id).eq('published',true).single();
 if(error||!h){root.innerHTML='<div class="empty">This hotel could not be found or is not published. <a href="hotels.html">Return to hotel search</a>.</div>';return;}
 window.currentHotelDb=h;document.title=h.name+' | StayEase';const rooms=h.room_types||[];const tags=(h.hotel_amenities||[]).map(x=>x.amenity_catalog?.name).filter(Boolean);
 root.innerHTML=`<div class="section-head"><div><span class="tag">${escapeHtml(h.category)}</span><h1 style="margin:12px 0 5px">${escapeHtml(h.name)}</h1><p class="sub">⌖ ${escapeHtml(h.location)}　 <span class="rating">★ ${Number(h.rating||0).toFixed(1)}</span></p></div><div class="price">${rooms.length?money(Math.round(Math.min(...rooms.map(r=>Number(r.price_per_night)))*(1-Number(h.promo_discount_percent||0)/100))):'Contact hotel'} <small>/ night from</small>${Number(h.promo_discount_percent||0)>0?`<div class="muted"><s>${money(Math.min(...rooms.map(r=>Number(r.price_per_night))))}</s> · ${Number(h.promo_discount_percent)}% offer</div>`:''}</div></div><div class="gallery"><img src="${escapeHtml(h.image_url||'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=900')}" alt="${escapeHtml(h.name)}"></div><div class="detail-layout" style="margin-top:25px"><div><section class="panel"><h3>About this hotel</h3><p class="sub">${escapeHtml(h.description||'')}</p><h3 style="margin-top:25px">Amenities</h3><div class="stat-row">${tags.map(a=>`<span class="tag">${escapeHtml(a)}</span>`).join('')||'<span class="muted">No amenities recorded.</span>'}</div></section><section class="panel" style="margin-top:20px"><h3>Guest reviews</h3><div id="hotel-reviews"><p class="muted">Loading reviews…</p></div></section></div><aside class="panel"><h3>Choose your rooms</h3><p class="sub">Prices are read from the hotel database.</p>${rooms.length?`<div class="room-row"><strong>Room type</strong><select id="room-type" class="control">${rooms.map(r=>`<option value="${r.id}">${escapeHtml(r.name)} · ${money(r.price_per_night)}/night</option>`).join('')}</select></div><div class="room-row"><strong>Number of rooms</strong><input id="room-count" class="control" type="number" min="1" max="10" value="1" style="width:85px"></div><div class="room-row"><strong>Check-in</strong><input id="detail-checkin" class="control" type="date"></div><div class="room-row"><strong>Check-out</strong><input id="detail-checkout" class="control" type="date"></div><div class="staycoin-redeem"><label><input type="checkbox" id="redeem-staycoins"> Use StayCoins (500 coins = ₹500 off)</label><small id="staycoin-balance" class="muted">Checking your balance…</small></div><div style="padding:18px 0"><div class="muted">Estimated total</div><div class="price" id="total-price">—</div><small class="muted" id="price-breakdown">Select dates to estimate</small><small class="muted" id="discount-breakdown"></small></div><button style="width:100%" onclick="createBooking('${h.id}')">Reserve this hotel</button>`:'<p class="muted">No room types have been published for this hotel yet.</p>'}<p class="muted" style="text-align:center;margin-bottom:0">Booking dates and total are validated by Supabase.</p></aside></div>`;const reviewSection=root.querySelector('#hotel-reviews')?.closest('section');if(reviewSection)root.appendChild(reviewSection);
 let availableStayCoins=0;const coinBox=document.querySelector('#redeem-staycoins');if(coinBox){const {data:{user:coinUser}}=await supabaseClient.auth.getUser();if(coinUser){const {data:coinProfile}=await supabaseClient.from('profiles').select('staycoins').eq('id',coinUser.id).single();availableStayCoins=Number(coinProfile?.staycoins||0);}document.querySelector('#staycoin-balance').textContent=`Your balance: ${availableStayCoins} StayCoins. Redeem in blocks of 500; maximum discount is 20% of the booking.`;}const update=()=>{const room=rooms.find(r=>r.id===document.querySelector('#room-type')?.value);const count=Math.max(1,Math.min(10,Number(document.querySelector('#room-count')?.value)||1));const a=document.querySelector('#detail-checkin')?.value,b=document.querySelector('#detail-checkout')?.value;const nights=a&&b&&new Date(b)>new Date(a)?Math.ceil((new Date(b)-new Date(a))/86400000):0;const originalSubtotal=room&&nights?Number(room.price_per_night)*count*nights:0;const promoPercent=Number(h.promo_discount_percent||0);const promoDiscount=Math.round(originalSubtotal*promoPercent/100);const subtotal=originalSubtotal-promoDiscount;const redeem=!!coinBox?.checked;const coins=redeem?Math.min(Math.floor(availableStayCoins/500)*500,Math.floor(subtotal*.2/500)*500):0;document.querySelector('#total-price').textContent=originalSubtotal?money(subtotal-coins):'—';document.querySelector('#price-breakdown').textContent=nights?`${count} room(s) · ${nights} night(s) · ${money(originalSubtotal)}${promoDiscount?` − ${money(promoDiscount)} offer`:''} · offer subtotal ${money(subtotal)}`:'Select valid check-in and check-out dates';const disc=document.querySelector('#discount-breakdown');if(disc)disc.textContent=coins?`StayCoins discount: −${money(coins)} (${coins} coins)`:(redeem?'At least 500 coins and a ₹2,500 booking subtotal are required for redemption.':'');};['#room-type','#room-count','#detail-checkin','#detail-checkout','#redeem-staycoins'].forEach(sel=>{document.querySelector(sel)?.addEventListener('change',update);document.querySelector(sel)?.addEventListener('input',update)});const today=new Date().toISOString().slice(0,10);document.querySelector('#detail-checkin').min=today;document.querySelector('#detail-checkout').min=today;update();const {data:reviews,error:reviewError}=await supabaseClient.from('public_hotel_reviews').select('rating,review_text,created_at,customer_name').eq('hotel_id',id).order('created_at',{ascending:false}).limit(50);document.querySelector('#hotel-reviews').innerHTML=reviewError?'<p class="muted">Reviews are temporarily unavailable.</p>':`<p class="muted">Overall hotel rating: ★ ${Number(h.rating||0).toFixed(1)} · ${(reviews||[]).length} qualifying public reviews</p>`+((reviews||[]).length?reviews.map(r=>`<article class="review"><strong class="stars">${'★'.repeat(r.rating)}${'☆'.repeat(5-r.rating)}</strong><p>${escapeHtml(r.review_text)}</p><small class="muted">${escapeHtml(r.customer_name||'Verified guest')} · ${fmtTime(r.created_at)}</small></article>`).join(''):'<p class="muted">No positive customer reviews yet. Be the first to share your experience after your stay.</p>');
}
function isUuid(value){return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(String(value||''));}


async function renderHomePage(){
  const root=document.querySelector('#featured-hotels');
  if(!root)return;
  if(!supabaseClient){renderCards('#featured-hotels',demoHotels.slice(0,3));return;}
  const {data,error}=await supabaseClient.from('hotels')
    .select('id,name,location,category,rating,image_url,promo_discount_percent,room_types(price_per_night)')
    .eq('published',true).limit(3);
  if(error){root.innerHTML=`<div class="empty">Hotels could not be loaded: ${escapeHtml(error.message)}</div>`;return;}
  if(!data?.length){root.innerHTML='<div class="empty">No hotels have been published yet.</div>';return;}
  const cards=data.map(h=>({id:h.id,name:h.name,location:h.location,category:h.category,
    rating:Number(h.rating||0),discount:Number(h.promo_discount_percent||0),image:h.image_url||'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=900',
    price:Math.min(...(h.room_types||[]).map(r=>Number(r.price_per_night)).filter(Number.isFinite),0)||0}));
  renderCards('#featured-hotels',cards);
}


/* ==========================================================
   StayEase production repair layer
   Legacy localStorage demo booking/review paths are disabled.
   ========================================================== */

async function createBooking(id){
  if(!supabaseClient || !window.currentHotelDb){
    toast('This is a sample hotel preview. Connect Supabase and choose a published database hotel to book.');
    return;
  }
  const {data:{user}}=await supabaseClient.auth.getUser();
  if(!user){location.href='auth.html?next='+encodeURIComponent(location.href);return;}
  const room=document.querySelector('#room-type')?.value;
  const count=Number(document.querySelector('#room-count')?.value);
  const checkIn=document.querySelector('#detail-checkin')?.value;
  const checkOut=document.querySelector('#detail-checkout')?.value;
  if(!room || !Number.isInteger(count) || count<1 || count>10 || !checkIn || !checkOut || checkOut<=checkIn){
    toast('Please select valid room quantities and stay dates.');return;
  }
  const btn=document.querySelector('#hotel-detail aside button');
  if(btn){btn.disabled=true;btn.textContent='Saving booking…';}
  const {data,error}=await supabaseClient.rpc('create_booking',{
    p_hotel_id:window.currentHotelDb.id,
    p_room_type_id:room,
    p_room_count:count,
    p_check_in:checkIn,
    p_check_out:checkOut,
    p_redeem_staycoins:!!document.querySelector('#redeem-staycoins')?.checked
  });
  if(btn){btn.disabled=false;btn.textContent='Reserve this hotel';}
  if(error){toast(error.message);return;}
  toast('Your booking has been saved to your StayEase account.');
  setTimeout(()=>location.href='my-bookings.html',650);
}

function renderDemoHotelDetail(h){
  window.currentHotelDb=null;
  document.title=h.name+' | StayEase';
  const root=document.querySelector('#hotel-detail');if(!root)return;
  root.innerHTML=`<div class="section-head"><div><span class="tag">${escapeHtml(h.category)}</span><h1>${escapeHtml(h.name)}</h1><p class="sub">⌖ ${escapeHtml(h.location)} · Sample preview</p></div><div class="price">${money(h.price)} <small>/ night from</small></div></div>
  <div class="gallery">${(h.images||[]).map((src,i)=>`<img src="${escapeHtml(src)}" alt="${escapeHtml(h.name)} photo ${i+1}">`).join('')}</div>
  <div class="detail-layout" style="margin-top:25px"><div><section class="panel"><h3>About this hotel</h3><p class="sub">${escapeHtml(h.description)}</p><h3 style="margin-top:25px">Amenities</h3><div class="stat-row">${(h.amenities||[]).map(a=>`<span class="tag">${escapeHtml(a)}</span>`).join('')}</div></section>
  <section class="panel" style="margin-top:20px"><h3>Guest reviews</h3><p class="muted">No database reviews are available for this sample preview.</p></section></div>
  <aside class="panel"><h3>Booking unavailable</h3><p class="sub">This sample hotel is for design preview only. Published hotels from the connected StayEase database can be booked securely.</p><a class="btn" href="hotels.html">Explore available hotels</a></aside></div>`;
}

async function renderBookings(){
  const up=document.querySelector('#upcoming-list');
  const past=document.querySelector('#past-list');
  const cancelled=document.querySelector('#cancelled-list');
  const note=document.querySelector('#booking-login-note');
  const {data:{user}}=supabaseClient?await supabaseClient.auth.getUser():{data:{user:null}};
  if(!supabaseClient || !user){
    if(note){note.style.display='block';note.innerHTML='Please <a href="auth.html">sign in</a> to access bookings stored in your StayEase account.';}
    [up,past,cancelled].forEach(el=>{if(el)el.innerHTML='';});
    return;
  }
  if(note)note.style.display='none';
  // The RPC performs date-based status refresh before the RLS-protected rows are fetched.
  const {error:refreshError}=await supabaseClient.rpc('my_bookings');
  if(refreshError){
    if(up)up.innerHTML=`<div class="empty">Could not refresh bookings: ${escapeHtml(refreshError.message)}</div>`;
    return;
  }
  const {data:bookings,error}=await supabaseClient.from('bookings')
    .select('id,hotel_id,room_type_id,room_count,check_in,check_out,total_price,price_before_discount,discount_amount,promotion_discount_amount,staycoins_used,status,created_at,hotels(name,location,image_url),room_types(name),reviews(id)')
    .eq('user_id',user.id).order('created_at',{ascending:false});
  if(error){if(up)up.innerHTML=`<div class="empty">${escapeHtml(error.message)}</div>`;return;}
  const make=b=>`<div class="booking-item"><img src="${escapeHtml(b.hotels?.image_url||'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=500')}" alt="">
    <div class="booking-info"><span class="pill">${escapeHtml(b.status)}</span><h3>${escapeHtml(b.hotels?.name||'Hotel')}</h3>
    <p class="muted">${escapeHtml(b.hotels?.location||'')} · ${escapeHtml(b.room_types?.name||'Room')} × ${b.room_count}</p>
    <p class="muted">${b.check_in} → ${b.check_out}</p>
    <p class="muted">Original price: ${money(b.price_before_discount??b.total_price)}</p>
    ${Number(b.promotion_discount_amount||0)>0?`<p class="muted">Hotel offer discount: −${money(b.promotion_discount_amount)}</p>`:''}
    ${Number(b.discount_amount||0)>0?`<p class="muted">StayCoins discount: −${money(b.discount_amount)} · ${b.staycoins_used} coins redeemed</p>`:''}
    <strong>Final booking amount: ${money(b.total_price)}</strong>
    ${b.status==='completed'?(b.reviews?.length?'<p class="muted">Review submitted — thank you!</p>':`<div style="margin-top:12px"><select id="stars-${b.id}" class="control"><option value="5">★★★★★ — 5 stars</option><option value="4">★★★★☆ — 4 stars</option><option value="3">★★★☆☆ — 3 stars</option><option value="2">★★☆☆☆ — 2 stars</option><option value="1">★☆☆☆☆ — 1 star</option></select><textarea id="review-${b.id}" class="control" rows="2" maxlength="3000" placeholder="Share your experience" style="margin:8px 0;width:min(420px,100%)"></textarea><button class="btn small" onclick="submitReview('${b.id}')">Submit review</button></div>`):''}
    </div></div>`;
  const upcoming=bookings.filter(b=>b.status==='upcoming');
  const completed=bookings.filter(b=>b.status==='completed');
  const cancelledRows=bookings.filter(b=>b.status==='cancelled');
  if(up)up.innerHTML=upcoming.map(make).join('')||'<div class="empty">No upcoming reservations yet. <a href="hotels.html">Explore hotels</a>.</div>';
  if(past)past.innerHTML=completed.map(make).join('')||'<div class="empty">Your completed stays and reviews will appear here.</div>';
  if(cancelled)cancelled.innerHTML=cancelledRows.map(make).join('')||'<div class="empty">No cancelled bookings.</div>';
}

async function submitReview(id){
  if(!supabaseClient){toast('Connect to StayEase to submit a review.');return;}
  const rating=Number(document.querySelector('#stars-'+id)?.value);
  const body=document.querySelector('#review-'+id)?.value.trim();
  if(!Number.isInteger(rating)||rating<1||rating>5){toast('Choose a rating from 1 to 5 stars.');return;}
  if(!body){toast('Please write a short review.');return;}
  const {data:{user}}=await supabaseClient.auth.getUser();
  if(!user){toast('Please sign in.');return;}
  const {data:booking,error:bookingError}=await supabaseClient.from('bookings')
    .select('hotel_id,status,check_out').eq('id',id).eq('user_id',user.id).single();
  if(bookingError||booking?.status!=='completed'||booking.check_out>new Date().toISOString().slice(0,10)){
    toast('Only completed stays can be reviewed.');return;
  }
  const {error}=await supabaseClient.from('reviews').insert({
    booking_id:id,user_id:user.id,hotel_id:booking.hotel_id,rating,review_text:body
  });
  if(error){toast(error.code==='23505'?'A review has already been submitted for this booking.':error.message);return;}
  toast('Review submitted. Thank you!');
  await renderBookings();
}

async function renderOwnerDashboard(){
  const note=document.querySelector('#owner-access-note');
  const workspace=document.querySelector('#owner-workspace');
  if(!note||!workspace)return;
  if(!supabaseClient){note.textContent='Configure Supabase to use the secure management dashboard.';return;}
  const {data:{user}}=await supabaseClient.auth.getUser();
  if(!user){note.innerHTML='Please <a href="auth.html">sign in</a> with an approved Hotel Owner or Administrator account.';return;}
  const {error:statusRefreshError}=await supabaseClient.rpc('refresh_booking_statuses');
  if(statusRefreshError){note.textContent='Booking status refresh failed: '+statusRefreshError.message;return;}
  const {data:profile,error:profileError}=await supabaseClient.from('profiles')
    .select('id,full_name,role').eq('id',user.id).single();
  if(profileError||!profile||!['hotel_owner','admin'].includes(profile.role)){
    note.textContent='Management access is not enabled for this account.';return;
  }
  const {data:hotels,error}=await supabaseClient.from('hotels')
    .select('id,name,location,category,description,image_url,rating,published,owner_id,owner_name')
    .order('name');
  if(error){note.textContent=error.message;return;}
  const rows=hotels||[];
  if(!rows.length){note.textContent='No hotels are currently assigned to this account.';return;}
  note.hidden=true;workspace.hidden=false;
  const isAdmin=profile.role==='admin';
  const adminPanel=document.querySelector('#admin-hotels-panel');
  if(adminPanel)adminPanel.hidden=!isAdmin;
  const ownerPanel=document.querySelector('#owner-management-panel');
  const ownerBookingsPanel=document.querySelector('#owner-bookings')?.closest('section');
  const ownerReviewsPanel=document.querySelector('#owner-reviews')?.closest('section');
  if(ownerBookingsPanel)ownerBookingsPanel.hidden=isAdmin;
  if(ownerReviewsPanel)ownerReviewsPanel.hidden=isAdmin;
  if(ownerPanel)ownerPanel.hidden=isAdmin;

  // All figures come from Supabase booking/review records, not demo fixtures.
  const hotelIds=rows.map(h=>h.id);
  let bookingQuery=supabaseClient.from('bookings').select('id,hotel_id,total_price,price_before_discount,discount_amount,status');
  let reviewQuery=supabaseClient.from('reviews').select('id,hotel_id,rating');
  const [{data:allBookings,error:bookingError},{data:allReviews,error:reviewError}]=await Promise.all([
    bookingQuery.in('hotel_id',hotelIds),reviewQuery.in('hotel_id',hotelIds)
  ]);
  if(bookingError||reviewError){note.hidden=false;note.textContent=bookingError?.message||reviewError?.message;workspace.hidden=true;return;}
  const activeBookings=(allBookings||[]).filter(b=>b.status!=='cancelled');
  const gross=activeBookings.reduce((s,b)=>s+Number(b.price_before_discount??b.total_price),0);
  const discounts=activeBookings.reduce((s,b)=>s+Number(b.discount_amount||0),0);
  const net=activeBookings.reduce((s,b)=>s+Number(b.total_price),0);
  const avg=allReviews?.length?(allReviews.reduce((s,r)=>s+Number(r.rating),0)/allReviews.length).toFixed(2):'—';
  document.querySelector('#owner-stats').innerHTML=[
    ['Hotels',rows.length],['Bookings',(allBookings||[]).length],['Gross booking value',money(gross)],
    ['StayCoins discounts',money(discounts)],['Net booking value',money(net)],
    ['Average rating',avg],['Customer reviews',(allReviews||[]).length]
  ].map(([k,v])=>`<div class="panel stat-card"><div class="muted">${k}</div><strong>${v}</strong></div>`).join('');

  if(isAdmin){
    const list=document.querySelector('#admin-hotels-list');
    if(list)list.innerHTML=rows.map(h=>{
      const allHotelBookings=(allBookings||[]).filter(b=>b.hotel_id===h.id);
      const bs=allHotelBookings.filter(b=>b.status!=='cancelled');
      const rs=(allReviews||[]).filter(r=>r.hotel_id===h.id);
      const rev=rs.length?(rs.reduce((s,r)=>s+Number(r.rating),0)/rs.length).toFixed(1):'—';
      const grossHotel=bs.reduce((s,b)=>s+Number(b.price_before_discount??b.total_price),0);
      const netHotel=bs.reduce((s,b)=>s+Number(b.total_price),0);
      return `<article class="panel"><span class="tag">${escapeHtml(h.category||'Hotel')}</span><h3>${escapeHtml(h.name)}</h3><p class="muted">${escapeHtml(h.location)} · ${h.published?'Published':'Unpublished'}</p><p class="muted">${allHotelBookings.length} total bookings · ${rs.length} reviews · ${rev} ★</p><p class="muted">Gross ${money(grossHotel)} · Net ${money(netHotel)}</p><button class="btn small" onclick="renderAdminHotelDetail('${h.id}')">View hotel</button></article>`;
    }).join('');
    window.stayEaseAdminHotels=rows;
  }else{
    const select=document.querySelector('#owner-hotel-select');
    if(select)select.innerHTML=rows.map(h=>`<option value="${h.id}">${escapeHtml(h.name)} · ${escapeHtml(h.location)}</option>`).join('');
    if(select){select.onchange=()=>renderOwnerProperty(select.value,profile);await renderOwnerProperty(select.value,profile);}
  }
}

async function renderAdminHotelDetail(hotelId){
  const root=document.querySelector('#admin-hotel-detail');
  if(!root||!supabaseClient)return;
  root.innerHTML='<p class="muted">Loading hotel records…</p>';
  const [{data:h,error:hotelError},{data:bookings,error:bookingError},{data:reviews,error:reviewError}]=await Promise.all([
    supabaseClient.from('hotels').select('id,name,location,category,description,published,owner_name,owner_id,hotel_amenities(amenity_catalog(name))').eq('id',hotelId).single(),
    supabaseClient.from('bookings').select('id,user_id,check_in,check_out,total_price,price_before_discount,discount_amount,status,room_types(name)').eq('hotel_id',hotelId).order('created_at',{ascending:false}),
    supabaseClient.from('reviews').select('id,rating,review_text,created_at,user_id').eq('hotel_id',hotelId).order('created_at',{ascending:false})
  ]);
  const err=hotelError||bookingError||reviewError;
  if(err){root.innerHTML=`<div class="empty">${escapeHtml(err.message)}</div>`;return;}
  const reviewerIds=[...new Set((reviews||[]).map(r=>r.user_id).filter(Boolean))];
  const {data:reviewerProfiles}=reviewerIds.length?await supabaseClient.from('community_profiles').select('id,full_name').in('id',reviewerIds):{data:[]};
  const reviewerNames=new Map((reviewerProfiles||[]).map(p=>[p.id,p.full_name]));
  const allHotelBookings=bookings||[];
  const active=allHotelBookings.filter(b=>b.status!=='cancelled');
  const gross=active.reduce((s,b)=>s+Number(b.price_before_discount??b.total_price),0);
  const discount=active.reduce((s,b)=>s+Number(b.discount_amount||0),0);
  const net=active.reduce((s,b)=>s+Number(b.total_price),0);
  const reviewsList=reviews||[];
  const average=reviewsList.length?(reviewsList.reduce((s,r)=>s+Number(r.rating),0)/reviewsList.length).toFixed(2):'—';
  root.innerHTML=`<div class="panel"><div class="section-head"><div><span class="tag">${escapeHtml(h.category||'Hotel')} · ${h.published?'Published':'Unpublished'}</span><h2>${escapeHtml(h.name)}</h2><p class="sub">${escapeHtml(h.location)}</p></div><button class="btn secondary small" onclick="document.querySelector('#admin-hotel-detail').innerHTML=''">Close</button></div>
    <p>${escapeHtml(h.description||'No description recorded.')}</p><p class="muted">Owner: ${escapeHtml(h.owner_name||h.owner_id||'Unassigned')}</p>
    <h3>Amenities</h3><p>${(h.hotel_amenities||[]).map(x=>escapeHtml(x.amenity_catalog?.name||'')).filter(Boolean).join(' · ')||'No amenities recorded.'}</p>
    <div class="grid owner-stats">
      <div class="panel stat-card"><div class="muted">Total bookings</div><strong>${allHotelBookings.length}</strong></div>
      <div class="panel stat-card"><div class="muted">Non-cancelled bookings</div><strong>${active.length}</strong></div>
      <div class="panel stat-card"><div class="muted">Gross booking value</div><strong>${money(gross)}</strong></div>
      <div class="panel stat-card"><div class="muted">StayCoins discounts</div><strong>${money(discount)}</strong></div>
      <div class="panel stat-card"><div class="muted">Net booking value</div><strong>${money(net)}</strong></div>
      <div class="panel stat-card"><div class="muted">Average rating</div><strong>${average}</strong></div>
      <div class="panel stat-card"><div class="muted">All reviews</div><strong>${reviewsList.length}</strong></div>
    </div><p class="muted">These are booking values, not collected payment revenue; payment processing is not configured.</p>
    <h3>Booking history</h3>${allHotelBookings.length?`<div class="table-scroll"><table class="data-table"><thead><tr><th>Booking</th><th>Stay dates</th><th>Room</th><th>Gross</th><th>Discount</th><th>Net</th><th>Status</th></tr></thead><tbody>${allHotelBookings.map(b=>`<tr><td>${escapeHtml(b.id.slice(0,8))}</td><td>${b.check_in} → ${b.check_out}</td><td>${escapeHtml(b.room_types?.name||'—')}</td><td>${money(b.price_before_discount??b.total_price)}</td><td>${money(b.discount_amount||0)}</td><td>${money(b.total_price)}</td><td>${escapeHtml(b.status)}</td></tr>`).join('')}</tbody></table></div>`:'<p class="muted">No bookings recorded.</p>'}
    <h3 style="margin-top:24px">All customer reviews (including 1- and 2-star reviews)</h3>${reviewsList.length?reviewsList.map(r=>`<article class="review"><strong>${'★'.repeat(r.rating)}${'☆'.repeat(5-r.rating)} · ${r.rating}/5</strong><p>${escapeHtml(r.review_text)}</p><small class="muted">${escapeHtml(reviewerNames.get(r.user_id)||'Verified guest')} · ${fmtTime(r.created_at)}</small></article>`).join(''):'<p class="muted">No customer reviews yet.</p>'}
  </div>`;
}

async function renderOwnerProperty(hotelId,profile){
  const root=document.querySelector('#amenity-manager');
  if(!root||!hotelId)return;
  const [{data:amenities,error:aErr},{data:catalog,error:cErr},{data:bookings,error:bErr},{data:reviews,error:rErr}]=await Promise.all([
    supabaseClient.from('hotel_amenities').select('amenity_id,amenity_catalog(id,name)').eq('hotel_id',hotelId),
    supabaseClient.from('amenity_catalog').select('id,name').order('name'),
    supabaseClient.from('bookings').select('id,check_in,check_out,total_price,price_before_discount,discount_amount,status,room_types(name)').eq('hotel_id',hotelId).order('created_at',{ascending:false}).limit(50),
    supabaseClient.from('reviews').select('rating,review_text,created_at,user_id').eq('hotel_id',hotelId).order('created_at',{ascending:false})
  ]);
  const err=aErr||cErr||bErr||rErr;
  if(err){root.innerHTML=`<p class="muted">${escapeHtml(err.message)}</p>`;return;}
  const reviewerIds=[...new Set((reviews||[]).map(r=>r.user_id).filter(Boolean))];
  const {data:reviewerProfiles}=reviewerIds.length?await supabaseClient.from('community_profiles').select('id,full_name').in('id',reviewerIds):{data:[]};
  const reviewerNames=new Map((reviewerProfiles||[]).map(p=>[p.id,p.full_name]));
  const active=new Set((amenities||[]).map(x=>x.amenity_id));
  root.innerHTML=`<p class="sub">Select only amenities this property actually provides. Changes are saved to Supabase.</p><div class="amenity-check-grid">${(catalog||[]).map(x=>`<label><input type="checkbox" data-amenity="${x.id}" ${active.has(x.id)?'checked':''}> ${escapeHtml(x.name)}</label>`).join('')}</div><button id="save-amenities" class="btn" style="margin-top:16px">Save hotel amenities</button>`;
  document.querySelector('#save-amenities').onclick=async()=>{
    const chosen=[...document.querySelectorAll('#amenity-manager [data-amenity]:checked')].map(x=>x.dataset.amenity);
    const {error:delErr}=await supabaseClient.from('hotel_amenities').delete().eq('hotel_id',hotelId);
    if(delErr){toast(delErr.message);return;}
    const {error:insErr}=chosen.length?await supabaseClient.from('hotel_amenities').insert(chosen.map(amenity_id=>({hotel_id:hotelId,amenity_id}))):{error:null};
    toast(insErr?insErr.message:'Hotel amenities saved.');
  };
  const bookingRoot=document.querySelector('#owner-bookings');
  if(bookingRoot)bookingRoot.innerHTML=(bookings||[]).length?`<div class="table-scroll"><table class="data-table"><thead><tr><th>Stay dates</th><th>Room</th><th>Amount</th><th>Status</th></tr></thead><tbody>${bookings.map(b=>`<tr><td>${b.check_in} → ${b.check_out}</td><td>${escapeHtml(b.room_types?.name||'—')}</td><td>${money(b.total_price)}</td><td>${escapeHtml(b.status)}</td></tr>`).join('')}</tbody></table></div>`:'<p class="muted">No bookings recorded yet.</p>';
  const reviewRoot=document.querySelector('#owner-reviews');
  if(reviewRoot)reviewRoot.innerHTML=(reviews||[]).length?reviews.map(r=>`<article class="review"><strong>${'★'.repeat(r.rating)}${'☆'.repeat(5-r.rating)}</strong><p>${escapeHtml(r.review_text)}</p><small class="muted">${escapeHtml(reviewerNames.get(r.user_id)||'Guest')} · ${fmtTime(r.created_at)}</small></article>`).join(''):'<p class="muted">No guest reviews yet.</p>';
}


async function renderModerationQueue(){
  const panel=document.querySelector('#community-moderation');
  const root=document.querySelector('#moderation-queue');
  const termsRoot=document.querySelector('#blocked-terms-admin');
  if(!panel||!root)return;
  panel.hidden=false;
  const {data,error}=await supabaseClient.from('community_messages')
    .select('id,body,user_id,status,flagged_reason,created_at')
    .eq('status','flagged').order('created_at',{ascending:false}).limit(50);
  if(error){root.textContent=error.message;return;}
  root.innerHTML=data.length?data.map(r=>`<article class="review"><strong>Flagged message</strong><p>${escapeHtml(r.body)}</p><small class="muted">Reason: ${escapeHtml(r.flagged_reason||'Community report')}</small><div class="moderation-actions"><button class="btn small" onclick="moderateMessage('${r.id}','delete')">Remove message</button><button class="btn secondary small" onclick="moderateMessage('${r.id}','restore')">Restore</button><button class="btn secondary small" onclick="moderateUser('${r.user_id}','suspend')">Suspend user</button><button class="btn secondary small" onclick="moderateUser('${r.user_id}','ban')">Ban user</button></div></article>`).join(''):'<p class="muted">No flagged messages.</p>';
  if(!termsRoot)return;
  const {data:terms,error:termsError}=await supabaseClient.from('community_blocked_terms')
    .select('term,active').order('term');
  if(termsError){termsRoot.innerHTML=`<p class="muted">Blocked terms could not be loaded: ${escapeHtml(termsError.message)}</p>`;return;}
  termsRoot.innerHTML=`<h3>Prohibited-word list</h3><p class="muted">Terms are checked by the database before a message is accepted. Inactive terms are retained but not enforced.</p>
    <form id="blocked-term-form" class="toolbar"><input id="blocked-term-input" class="control" maxlength="100" placeholder="Add a prohibited term" required><button class="btn small" type="submit">Add term</button></form>
    <div class="amenity-check-grid">${(terms||[]).map(t=>`<div class="panel"><label><input type="checkbox" data-blocked-term="${escapeHtml(t.term)}" ${t.active?'checked':''}> ${escapeHtml(t.term)}</label><button class="report-link" data-delete-term="${escapeHtml(t.term)}">Remove</button></div>`).join('')}</div>`;
  document.querySelector('#blocked-term-form')?.addEventListener('submit',async e=>{
    e.preventDefault();
    const term=document.querySelector('#blocked-term-input').value.trim().toLowerCase();
    if(!term)return;
    const {error}=await supabaseClient.from('community_blocked_terms').insert({term,active:true});
    if(error){toast(error.message);return;}
    toast('Prohibited term added.');await renderModerationQueue();
  });
  termsRoot.querySelectorAll('[data-blocked-term]').forEach(el=>el.addEventListener('change',async()=>{
    const {error}=await supabaseClient.from('community_blocked_terms')
      .update({active:el.checked}).eq('term',el.dataset.blockedTerm);
    if(error){toast(error.message);el.checked=!el.checked;}else toast('Prohibited term setting updated.');
  }));
  termsRoot.querySelectorAll('[data-delete-term]').forEach(el=>el.addEventListener('click',async()=>{
    const term=el.dataset.deleteTerm;
    if(!confirm(`Remove "${term}" from the prohibited-word list?`))return;
    const {error}=await supabaseClient.from('community_blocked_terms').delete().eq('term',term);
    if(error){toast(error.message);return;}
    toast('Prohibited term removed.');await renderModerationQueue();
  }));
}
