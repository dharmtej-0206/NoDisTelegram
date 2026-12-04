#import "Headers.h"
#import <objc/message.h>

#define kChannelsReadHistory -871347913

%hook MTRequest
%property (nonatomic, strong) NSData *fakeData;
%property (nonatomic, strong) NSNumber *functionID;

- (void)setPayload:(NSData *)payload metadata:(id)metadata shortMetadata:(id)shortMetadata responseParser:(id (^)(NSData *))responseParser {
	if (!payload || payload.length < 4) {
		%orig(payload, metadata, shortMetadata, responseParser);
		return;
	}

	// Extract Function id 
	int32_t functionID = 0;
	[payload getBytes:&functionID length:4];
	self.functionID = [NSNumber numberWithInt:functionID];
	
	//customLog(@"Function id: %d", functionID);
	
	id(^hooked_block)(NSData *) = ^(NSData *inputData) {
		NSNumber *functionIDNumber = [NSNumber numberWithUnsignedInt:functionID];
		NSData *fuck = [TLParser handleResponse:inputData functionID:functionIDNumber];
		id result;
		if (fuck) {
			result = responseParser(fuck);
		} else {
			result = responseParser(inputData);
		}
		return result;
	};
	
	switch (functionID) {
		case kAccountUpdateOnlineStatus:
		   handleOnlineStatus(self, payload);
		   break;
		case kMessagesSetTypingAction:
		   handleSetTyping(self, payload);
		   break;
		case kMessagesReadHistory:
		   handleMessageReadReceipt(self, payload);
		   break;
		case kStoriesReadStories:
		   handleStoriesReadReceipt(self, payload);
		   break;
		case kGetSponsoredMessages:
		   handleGetSponsoredMessages(self, payload);
		   break;
		case kChannelsReadHistory:
		   handleChannelsReadReceipt(self, payload);
		   break;
		case kContactsSearch:
		   handleBlockGlobalChannelSearch(self, payload);
		   break;
		case kChannelsGetChannelRecommendations:
		   handleBlockChannelRecommendations(self, payload);
		   break;
		case kChannelsSearchPosts:
		   handleBlockGlobalChannelPosts(self, payload);
		   break;
		case kBotsGetPopularAppBots:
		   handleBlockPopularApps(self, payload);
		   break;
		default:
		   break;
		   
	}

	// Fallback by metadata name in case Telegram 13.x updated a search RPC constructor ID
	if (!self.fakeData && metadata != nil) {
		NSString *metaDesc = [metadata description];
		if ([metaDesc containsString:@"contacts.search"]) {
			handleBlockGlobalChannelSearch(self, payload);
		} else if ([metaDesc containsString:@"channels.getChannelRecommendations"]) {
			handleBlockChannelRecommendations(self, payload);
		} else if ([metaDesc containsString:@"channels.searchPosts"]) {
			handleBlockGlobalChannelPosts(self, payload);
		} else if ([metaDesc containsString:@"bots.getPopularAppBots"] ||
		           [metaDesc containsString:@"getPopularAppBots"]) {
			handleBlockPopularApps(self, payload);
		}
	}

	// Fast Download Boost: prioritize media file fetch requests when enabled
	if ([[NSUserDefaults standardUserDefaults] boolForKey:kEnableFastDownload]) {
		BOOL isFileFetch = (functionID == kUploadGetFile || functionID == kUploadGetCdnFile);
		if (!isFileFetch && metadata != nil) {
			NSString *metaDesc = [metadata description];
			isFileFetch = [metaDesc containsString:@"upload.getFile"] || [metaDesc containsString:@"upload.getCdnFile"];
		}
		if (isFileFetch) {
			if ([self respondsToSelector:@selector(setHasHighPriority:)]) {
				((void (*)(id, SEL, BOOL))objc_msgSend)(self, @selector(setHasHighPriority:), YES);
			}
			if ([self respondsToSelector:@selector(setDependsOnPasswordEntry:)]) {
				((void (*)(id, SEL, BOOL))objc_msgSend)(self, @selector(setDependsOnPasswordEntry:), NO);
			}
		}
	}
	
	if ([[NSUserDefaults standardUserDefaults] boolForKey:@"disableForwardRestriction"]) {
		%orig(payload, metadata, shortMetadata, hooked_block);
	} else {
		%orig(payload, metadata, shortMetadata, responseParser);
	}
}

%end


// Manager which handles requests
%hook MTRequestMessageService

- (void)addRequest:(MTRequest *)request {
    if (request.fakeData) {
        @try {
             if (request.completed) {
                 NSTimeInterval currentTime = [[NSDate date] timeIntervalSince1970];

                 MTRequestResponseInfo *info = [[%c(MTRequestResponseInfo) alloc] initWithNetworkType:1 
					     timestamp:currentTime 
						  duration:0.045
					   ];
						
						id result = request.responseParser(request.fakeData);
						request.completed(result, info, nil);
             }
         } @catch (NSException *exception) {
             customLog2(@"Exception in MTRequestMessageService hook: %@", exception);
         }
        return;
    }
    %orig;
}

%end

// Sideloading fix: ensure Telegram always gets a valid App Group container URL
%hook NSFileManager
- (NSURL *)containerURLForSecurityApplicationGroupIdentifier:(NSString *)groupIdentifier {
    NSURL *url = %orig;
    if (url != nil || groupIdentifier.length == 0) {
        return url;
    }
    NSString *appSupport = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject;
    if (appSupport.length == 0) return nil;
    NSString *fallbackPath = [[appSupport stringByAppendingPathComponent:@"TGExtraAppGroup"] stringByAppendingPathComponent:groupIdentifier];
    [[NSFileManager defaultManager] createDirectoryAtPath:fallbackPath withIntermediateDirectories:YES attributes:nil error:nil];
    return [NSURL fileURLWithPath:fallbackPath isDirectory:YES];
}
%end
