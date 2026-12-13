package {
    import flash.display.Loader;
    import flash.display.Sprite;
    import flash.display.StageAlign;
    import flash.display.StageQuality;
    import flash.display.StageScaleMode;
    import flash.events.ErrorEvent;
    import flash.events.Event;
    import flash.events.IOErrorEvent;
    import flash.events.LocationChangeEvent;
    import flash.events.MouseEvent;
    import flash.events.SecurityErrorEvent;
    import flash.events.UncaughtErrorEvent;
    import flash.geom.Rectangle;
    import flash.media.StageWebView;
    import flash.net.URLRequest;
    import flash.net.URLVariables;
    import flash.system.ApplicationDomain;
    import flash.system.LoaderContext;
    import flash.text.TextField;
    import flash.text.TextFieldType;
    import flash.text.TextFormat;

    public class Main extends Sprite {

        private var urlInput:TextField;
        private var statusText:TextField;
        private var fpsBtnText:TextField;
        private var webView:StageWebView;
        private var swfLoader:Loader;
        private var topBarHeight:int = 72;
        private var pendingAutoExtract:Boolean = false;
        private var fpsOptions:Array = [60, 90, 120, 144];
        private var fpsIndex:int = 2; // 120 FPS default

        public function Main() {
            stage.scaleMode = StageScaleMode.NO_SCALE;
            stage.align = StageAlign.TOP_LEFT;
            stage.frameRate = int(fpsOptions[fpsIndex]);
            stage.quality = StageQuality.LOW;

            loaderInfo.uncaughtErrorEvents.addEventListener(
                UncaughtErrorEvent.UNCAUGHT_ERROR,
                onUncaughtError
            );

            buildUi();
            stage.addEventListener(Event.RESIZE, onStageResize);
        }

        private function buildUi():void {
            var bg:Sprite = new Sprite();
            bg.graphics.beginFill(0x0B0E14);
            bg.graphics.drawRect(0, 0, stage.stageWidth, stage.stageHeight);
            bg.graphics.endFill();
            addChild(bg);

            var tfFormat:TextFormat = new TextFormat("_sans", 22, 0xF3F6FA);
            urlInput = new TextField();
            urlInput.type = TextFieldType.INPUT;
            urlInput.defaultTextFormat = tfFormat;
            urlInput.background = true;
            urlInput.backgroundColor = 0x1E2636;
            urlInput.border = true;
            urlInput.borderColor = 0x00E5FF;
            urlInput.text = "https://wartune.wan.com";
            urlInput.x = 12;
            urlInput.y = 12;
            urlInput.height = 48;
            urlInput.width = Math.max(180, stage.stageWidth - 480);
            addChild(urlInput);

            var btnWeb:Sprite = createButton("تصفح", 0x00E5FF, 0x0B0E14, 95);
            btnWeb.x = urlInput.x + urlInput.width + 8;
            btnWeb.y = 12;
            btnWeb.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void {
                pendingAutoExtract = false;
                openInStageWebView(urlInput.text);
            });
            addChild(btnWeb);

            var btnSwf:Sprite = createButton("تشغيل SWF", 0x7C4DFF, 0xFFFFFF, 125);
            btnSwf.x = btnWeb.x + 103;
            btnSwf.y = 12;
            btnSwf.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void {
                handleRunSwfClick();
            });
            addChild(btnSwf);

            var btnFps:Sprite = createButton(fpsOptions[fpsIndex] + " FPS", 0x1E2636, 0x00E5FF, 100);
            btnFps.x = btnSwf.x + 133;
            btnFps.y = 12;
            fpsBtnText = TextField(btnFps.getChildAt(0));
            btnFps.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void {
                fpsIndex = (fpsIndex + 1) % fpsOptions.length;
                var targetFps:int = int(fpsOptions[fpsIndex]);
                stage.frameRate = targetFps;
                fpsBtnText.text = targetFps + " FPS";
                statusText.text = "تم ضبط السرعة على " + targetFps + " فريم";
            });
            addChild(btnFps);

            var btnCloseWeb:Sprite = createButton("إخفاء", 0x283244, 0xF3F6FA, 85);
            btnCloseWeb.x = btnFps.x + 108;
            btnCloseWeb.y = 12;
            btnCloseWeb.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void {
                hideWebView();
            });
            addChild(btnCloseWeb);

            statusText = new TextField();
            statusText.defaultTextFormat = new TextFormat("_sans", 18, 0x00E5FF);
            statusText.x = 12;
            statusText.y = topBarHeight;
            statusText.width = stage.stageWidth - 24;
            statusText.height = 36;
            statusText.text = "سجل دخولك من تصفح ثم اضغط تشغيل SWF لاستخراج اللعبة تلقائياً";
            addChild(statusText);
        }

        private function createButton(label:String, bgColor:uint, textColor:uint, w:int):Sprite {
            var btn:Sprite = new Sprite();
            btn.graphics.beginFill(bgColor);
            btn.graphics.drawRoundRect(0, 0, w, 48, 10, 10);
            btn.graphics.endFill();

            var tf:TextField = new TextField();
            tf.defaultTextFormat = new TextFormat("_sans", 18, textColor, true);
            tf.text = label;
            tf.selectable = false;
            tf.mouseEnabled = false;
            tf.width = w - 12;
            tf.height = 32;
            tf.y = 10;
            tf.x = 6;
            btn.addChild(tf);
            return btn;
        }

        private function handleRunSwfClick():void {
            var rawUrl:String = urlInput.text;
            if (rawUrl.toLowerCase().indexOf(".swf") != -1) {
                loadExternalSwf(rawUrl, "");
                return;
            }
            if (webView != null) {
                statusText.text = "جاري البحث عن ملف اللعبة (.swf) داخل الصفحة...";
                injectSwfExtractor();
            } else {
                statusText.text = "افتح صفحة اللعبة بـ (تصفح) أولاً أو أدخل رابط .swf مباشر";
            }
        }

        private function injectSwfExtractor():void {
            if (!webView) return;
            var js:String = "javascript:(function(){" +
                "try{" +
                "var swf='';var vars='';" +
                "var em=document.querySelector('embed[src*=\".swf\"],embed[type*=\"flash\"]');" +
                "if(em){swf=em.src||'';vars=em.getAttribute('flashvars')||'';}" +
                "if(!swf){var ob=document.querySelector('object[data*=\".swf\"]');if(ob){swf=ob.data||'';}}" +
                "if(!swf){var pm=document.querySelector('object param[name=\"movie\" i],object param[name=\"src\" i]');if(pm){swf=pm.value||'';}}" +
                "if(!vars){var fv=document.querySelector('param[name=\"flashvars\" i]');if(fv){vars=fv.value||'';}}" +
                "if(!swf){var m=document.documentElement.innerHTML.match(/https?:\\/\\/[^\"'\\s<>]+\\.swf(?:\\?[^\"'\\s<>]*)?/i);if(m){swf=m[0];}}" +
                "if(swf){var a=document.createElement('a');a.href=swf;swf=a.href;" +
                "window.location='https://retroplay.local/?type=swf&swf='+encodeURIComponent(swf)+'&vars='+encodeURIComponent(vars);return;}" +
                "var ifr=document.querySelector('iframe[src]');" +
                "if(ifr&&ifr.src&&ifr.src.indexOf('about:')!==0){" +
                "window.location='https://retroplay.local/?type=frame&url='+encodeURIComponent(ifr.src);return;}" +
                "window.location='https://retroplay.local/?type=none';" +
                "}catch(e){window.location='https://retroplay.local/?type=err&msg='+encodeURIComponent(e.message);}" +
                "})();";
            webView.loadURL(js);
        }

        private function openInStageWebView(url:String):void {
            hideSwfLoader();
            if (!webView) {
                webView = new StageWebView(true);
                webView.stage = stage;
                webView.addEventListener(LocationChangeEvent.LOCATION_CHANGING, onLocationChanging);
                webView.addEventListener(Event.COMPLETE, function(e:Event):void {
                    if (webView.location && webView.location.indexOf("https://retroplay.local") != 0 && webView.location.indexOf("javascript:") != 0) {
                        urlInput.text = webView.location;
                        statusText.text = "تم التحميل: " + webView.location;
                        if (pendingAutoExtract) {
                            pendingAutoExtract = false;
                            injectSwfExtractor();
                        }
                    }
                });
            }
            webView.viewPort = new Rectangle(
                0,
                topBarHeight + 40,
                stage.stageWidth,
                stage.stageHeight - (topBarHeight + 40)
            );
            webView.loadURL(url);
            statusText.text = "جاري فتح الصفحة...";
        }

        private function onLocationChanging(e:LocationChangeEvent):void {
            var loc:String = e.location;
            if (loc.indexOf("https://retroplay.local/") != 0) return;

            e.preventDefault();
            var qIdx:int = loc.indexOf("?");
            if (qIdx == -1) return;

            var params:URLVariables = new URLVariables(loc.substr(qIdx + 1));
            var kind:String = params.type;

            if (kind == "swf" && params.swf) {
                var swfUrl:String = decodeURIComponent(params.swf);
                var flashVars:String = params.vars ? decodeURIComponent(params.vars) : "";
                urlInput.text = swfUrl;
                loadExternalSwf(swfUrl, flashVars);
            } else if (kind == "frame" && params.url) {
                var frameUrl:String = decodeURIComponent(params.url);
                statusText.text = "تم إيجاد إطار اللعبة، جاري فتحه لاستخراج SWF...";
                pendingAutoExtract = true;
                openInStageWebView(frameUrl);
            } else if (kind == "none") {
                statusText.text = "لم يتم العثور على ملف .swf مباشر في هذه الصفحة (قد يعتمد على JS ديناميكي)";
            } else if (kind == "err") {
                statusText.text = "خطأ استخراج: " + decodeURIComponent(params.msg || "");
            }
        }

        private function hideWebView():void {
            if (webView) {
                webView.stage = null;
                webView.dispose();
                webView = null;
            }
        }

        private function hideSwfLoader():void {
            if (swfLoader) {
                swfLoader.unloadAndStop(true);
                if (swfLoader.parent) removeChild(swfLoader);
                swfLoader = null;
            }
        }

        private function loadExternalSwf(swfUrl:String, flashVars:String):void {
            hideWebView();
            hideSwfLoader();

            statusText.text = "جاري تحميل SWF عبر محرك AIR: " + swfUrl;
            swfLoader = new Loader();
            swfLoader.y = topBarHeight + 40;

            swfLoader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(e:Event):void {
                statusText.text = "تم تشغيل SWF بنجاح على محرك AIR (" + stage.frameRate + " FPS)!";
            });
            swfLoader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, function(e:IOErrorEvent):void {
                statusText.text = "خطأ تحميل SWF: " + e.text;
            });
            swfLoader.contentLoaderInfo.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(e:SecurityErrorEvent):void {
                statusText.text = "خطأ أمان SWF: " + e.text;
            });

            addChild(swfLoader);
            var ctx:LoaderContext = new LoaderContext(false, ApplicationDomain.currentDomain);
            if (flashVars && flashVars.length > 0) {
                try {
                    var uv:URLVariables = new URLVariables(flashVars);
                    var pObj:Object = {};
                    for (var k:String in uv) {
                        pObj[k] = uv[k];
                    }
                    ctx.parameters = pObj;
                } catch (err:Error) {
                }
            }
            swfLoader.load(new URLRequest(swfUrl), ctx);
        }

        private function onStageResize(e:Event):void {
            if (webView) {
                webView.viewPort = new Rectangle(
                    0,
                    topBarHeight + 40,
                    stage.stageWidth,
                    stage.stageHeight - (topBarHeight + 40)
                );
            }
        }

        private function onUncaughtError(e:UncaughtErrorEvent):void {
            var msg:String = e.error is Error ? Error(e.error).message : String(e.error);
            if (e.error is ErrorEvent) msg = ErrorEvent(e.error).text;
            statusText.text = "خطأ AS3: " + msg;
        }
    }
}
